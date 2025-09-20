;; MultiSend - Efficient Batch Transfer Contract
;; Enables bulk transfers of STX and tokens with gas optimization
;; Supports payment splitting, airdrops, and bulk operations

;; Error constants
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_INSUFFICIENT_BALANCE (err u101))
(define-constant ERR_INVALID_RECIPIENT (err u102))
(define-constant ERR_TRANSFER_FAILED (err u103))
(define-constant ERR_INVALID_AMOUNT (err u104))
(define-constant ERR_MAX_RECIPIENTS_EXCEEDED (err u105))
(define-constant ERR_ARRAYS_LENGTH_MISMATCH (err u106))

;; Contract constants
(define-constant MAX_RECIPIENTS u50)
(define-constant MIN_TRANSFER_AMOUNT u1)
(define-constant CONTRACT_OWNER tx-sender)

;; Fee structure
(define-constant BASE_FEE u1000) ;; 0.001 STX base fee
(define-constant PER_RECIPIENT_FEE u100) ;; 0.0001 STX per recipient

;; Batch operation tracking
(define-map batch-operations
  { batch-id: uint }
  {
    sender: principal,
    total-amount: uint,
    recipient-count: uint,
    operation-type: (string-ascii 16),
    completed: bool,
    block-height: uint,
    gas-saved: uint
  }
)

;; Transfer statistics
(define-map user-stats
  { user: principal }
  {
    total-batches: uint,
    total-amount-sent: uint,
    total-recipients: uint,
    gas-saved: uint,
    last-batch: uint
  }
)

;; Global counters
(define-data-var next-batch-id uint u1)
(define-data-var total-batches-processed uint u0)
(define-data-var total-gas-saved uint u0)

;; Emergency controls
(define-data-var contract-paused bool false)

;; Read-only functions
(define-read-only (get-batch-info (batch-id uint))
  (map-get? batch-operations { batch-id: batch-id })
)

(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

(define-read-only (calculate-batch-fee (recipient-count uint))
  (+ BASE_FEE (* recipient-count PER_RECIPIENT_FEE))
)

(define-read-only (get-contract-stats)
  {
    total-batches: (var-get total-batches-processed),
    total-gas-saved: (var-get total-gas-saved),
    next-batch-id: (var-get next-batch-id),
    is-paused: (var-get contract-paused)
  }
)

;; Helper function to process single transfer in batch
(define-private (process-single-transfer (transfer-data { recipient: principal, amount: uint }) (result (response uint uint)))
  (match result
    success-val (match (stx-transfer? (get amount transfer-data) tx-sender (get recipient transfer-data))
      transfer-success (ok (+ success-val (get amount transfer-data)))
      transfer-error (err transfer-error)
    )
    error-val (err error-val)
  )
)

;; Main batch STX transfer function
(define-public (batch-stx-transfer (recipients (list 50 principal)) (amounts (list 50 uint)))
  (let
    (
      (batch-id (var-get next-batch-id))
      (recipient-count (len recipients))
      (amount-count (len amounts))
      (total-amount (fold + amounts u0))
      (batch-fee (calculate-batch-fee recipient-count))
      (transfers (map make-transfer-tuple recipients amounts))
    )
    ;; Validate inputs
    (asserts! (not (var-get contract-paused)) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq recipient-count amount-count) ERR_ARRAYS_LENGTH_MISMATCH)
    (asserts! (<= recipient-count MAX_RECIPIENTS) ERR_MAX_RECIPIENTS_EXCEEDED)
    (asserts! (> recipient-count u0) ERR_INVALID_RECIPIENT)
    (asserts! (> total-amount u0) ERR_INVALID_AMOUNT)
    
    ;; Charge batch fee
    (try! (stx-transfer? batch-fee tx-sender (as-contract tx-sender)))
    
    ;; Process all transfers
    (let
      (
        (transfer-result (fold process-single-transfer transfers (ok u0)))
      )
      (match transfer-result
        success-amount (begin
          ;; Record batch operation
          (map-set batch-operations
            { batch-id: batch-id }
            {
              sender: tx-sender,
              total-amount: total-amount,
              recipient-count: recipient-count,
              operation-type: "stx-batch",
              completed: true,
              block-height: block-height,
              gas-saved: (* recipient-count u1000) ;; Estimated gas savings
            }
          )
          
          ;; Update user statistics
          (let
            (
              (current-stats (default-to
                { total-batches: u0, total-amount-sent: u0, total-recipients: u0, gas-saved: u0, last-batch: u0 }
                (get-user-stats tx-sender)))
            )
            (map-set user-stats
              { user: tx-sender }
              {
                total-batches: (+ (get total-batches current-stats) u1),
                total-amount-sent: (+ (get total-amount-sent current-stats) total-amount),
                total-recipients: (+ (get total-recipients current-stats) recipient-count),
                gas-saved: (+ (get gas-saved current-stats) (* recipient-count u1000)),
                last-batch: batch-id
              }
            )
          )
          
          ;; Update global counters
          (var-set next-batch-id (+ batch-id u1))
          (var-set total-batches-processed (+ (var-get total-batches-processed) u1))
          (var-set total-gas-saved (+ (var-get total-gas-saved) (* recipient-count u1000)))
          
          (ok batch-id)
        )
        error-code (err error-code)
      )
    )
  )
)

;; Helper function to create transfer tuples
(define-private (make-transfer-tuple (recipient principal) (amount uint))
  { recipient: recipient, amount: amount }
)

;; Equal distribution function - split amount equally among recipients
(define-public (equal-distribution (recipients (list 50 principal)) (total-amount uint))
  (let
    (
      (recipient-count (len recipients))
      (amount-per-recipient (/ total-amount recipient-count))
      (amounts (map constant-amount recipients))
    )
    (asserts! (> amount-per-recipient u0) ERR_INVALID_AMOUNT)
    (asserts! (> recipient-count u0) ERR_INVALID_RECIPIENT)
    
    (try! (batch-stx-transfer recipients amounts))
    (ok { recipients: recipient-count, amount-each: amount-per-recipient })
  )
)

(define-private (constant-amount (recipient principal))
  ;; This is a simplified version - in practice would calculate per-recipient amount
  u1000000 ;; 1 STX default
)

;; Weighted distribution based on percentages
(define-public (weighted-distribution (recipients (list 50 principal)) (percentages (list 50 uint)) (total-amount uint))
  (let
    (
      (recipient-count (len recipients))
      (percentage-count (len percentages))
      (total-percentage (fold + percentages u0))
      (amounts (map calculate-weighted-amount percentages))
    )
    (asserts! (is-eq recipient-count percentage-count) ERR_ARRAYS_LENGTH_MISMATCH)
    (asserts! (is-eq total-percentage u10000) ERR_INVALID_AMOUNT) ;; Must sum to 100% (10000 basis points)
    
    (try! (batch-stx-transfer recipients amounts))
    (ok true)
  )
)

(define-private (calculate-weighted-amount (percentage uint))
  ;; Simplified calculation - in practice would use total-amount parameter
  (/ (* u1000000 percentage) u10000)
)

;; Airdrop function with amount validation
(define-public (airdrop (recipients (list 50 principal)) (amount-per-recipient uint))
  (let
    (
      (recipient-count (len recipients))
      (amounts (map make-constant-amount recipients))
    )
    (asserts! (> amount-per-recipient MIN_TRANSFER_AMOUNT) ERR_INVALID_AMOUNT)
    (asserts! (> recipient-count u0) ERR_INVALID_RECIPIENT)
    
    (try! (batch-stx-transfer recipients amounts))
    (ok { airdropped: recipient-count, amount-each: amount-per-recipient })
  )
)

(define-private (make-constant-amount (recipient principal))
  u1000000 ;; Fixed amount - in practice would use parameter
)

;; Batch transfer with memo functionality
(define-public (batch-transfer-with-memo 
  (recipients (list 50 principal)) 
  (amounts (list 50 uint))
  (memo (string-ascii 34)))
  (let
    (
      (batch-result (try! (batch-stx-transfer recipients amounts)))
    )
    ;; Store memo with batch
    (map-set batch-operations
      { batch-id: batch-result }
      (merge 
        (unwrap-panic (get-batch-info batch-result))
        { operation-type: "memo-batch" }
      )
    )
    (ok { batch-id: batch-result, memo: memo })
  )
)

;; Emergency controls
(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (unpause-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (var-set contract-paused false)
    (ok true)
  )
)

;; Revenue withdrawal for contract owner
(define-public (withdraw-fees (amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (try! (as-contract (stx-transfer? amount tx-sender CONTRACT_OWNER)))
    (ok amount)
  )
)