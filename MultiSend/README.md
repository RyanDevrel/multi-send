# MultiSend

An efficient batch transfer smart contract that enables users to send STX to multiple recipients in a single transaction, dramatically reducing gas costs and transaction complexity for bulk operations.

## Overview

MultiSend solves the expensive and cumbersome process of sending individual transactions to multiple recipients. Whether you're distributing payroll, running airdrops, or splitting payments, MultiSend bundles all transfers into one efficient operation.

## Key Features

- **Bulk STX Transfers**: Send to up to 50 recipients in a single transaction
- **Multiple Distribution Methods**: Equal splits, weighted distributions, and fixed airdrops
- **Significant Gas Savings**: ~1000 gas units saved per recipient vs individual transfers
- **Comprehensive Analytics**: Track your transfer history and savings
- **Memo Support**: Attach messages to batch transfers
- **Emergency Controls**: Pause functionality for security
- **Cost-Effective Fees**: Only 0.001 STX base + 0.0001 STX per recipient

## Transfer Methods

### Standard Batch Transfer
Send custom amounts to each recipient:
```clarity
(batch-stx-transfer 
  (list recipient1 recipient2 recipient3)
  (list u1000000 u2000000 u500000)) ;; 1, 2, 0.5 STX respectively
```

### Equal Distribution
Split a total amount equally among all recipients:
```clarity
(equal-distribution 
  (list recipient1 recipient2 recipient3)
  u10000000) ;; Split 10 STX equally (3.33 STX each)
```

### Weighted Distribution
Distribute based on percentage allocations:
```clarity
(weighted-distribution
  (list recipient1 recipient2 recipient3)
  (list u5000 u3000 u2000) ;; 50%, 30%, 20%
  u10000000) ;; Total 10 STX
```

### Airdrop
Send fixed amounts to multiple addresses:
```clarity
(airdrop
  (list recipient1 recipient2 recipient3)
  u1000000) ;; 1 STX to each
```

### Batch with Memo
Add message to your batch transfer:
```clarity
(batch-transfer-with-memo
  (list recipient1 recipient2)
  (list u1000000 u1000000)
  "Payroll March 2024")
```

## Cost Analysis

### Individual Transfers (Traditional Method)
- 10 recipients = 10 separate transactions
- High gas costs and time consuming
- Multiple transaction confirmations needed

### MultiSend Batch Transfer
- 10 recipients = 1 transaction
- **Base fee**: 0.001 STX
- **Per recipient**: 0.0001 STX × 10 = 0.001 STX
- **Total fee**: 0.002 STX
- **Gas saved**: ~10,000 units

## Core Functions

### Transfer Operations
- `batch-stx-transfer(recipients, amounts)` - Custom amounts batch transfer
- `equal-distribution(recipients, total-amount)` - Equal split distribution
- `weighted-distribution(recipients, percentages, total-amount)` - Percentage-based split
- `airdrop(recipients, amount-per-recipient)` - Fixed amount to all recipients

### Analytics & Tracking
- `get-user-stats(user)` - View your transfer history and savings
- `get-batch-info(batch-id)` - Details about specific batch operation
- `get-contract-stats()` - Overall network statistics
- `calculate-batch-fee(recipient-count)` - Preview transfer costs

### Utility Functions
- `batch-transfer-with-memo(recipients, amounts, memo)` - Transfer with message
- `pause-contract()` / `unpause-contract()` - Emergency controls (admin only)

## Use Cases

### Business Operations
- **Payroll**: Pay multiple employees in one transaction
- **Vendor Payments**: Bulk payments to suppliers
- **Profit Distribution**: Share revenues among stakeholders

### DeFi & Crypto Projects
- **Airdrop Campaigns**: Distribute tokens to community members
- **Yield Distribution**: Farming rewards to liquidity providers
- **Governance Rewards**: Compensate DAO participants

### Personal Finance
- **Bill Splitting**: Divide shared expenses among friends
- **Gift Distribution**: Send funds to multiple family members
- **Investment Distribution**: Allocate funds across multiple wallets

### Gaming & NFTs
- **Prize Distribution**: Bulk payouts to tournament winners
- **Royalty Payments**: Distribute earnings to creators
- **Community Rewards**: Incentivize active participants

## Security Features

- **Input Validation**: Comprehensive checks on all parameters
- **Array Length Matching**: Ensures recipients and amounts arrays match
- **Maximum Recipient Limits**: Caps at 50 recipients per batch for safety
- **Emergency Pause**: Admin can halt operations if needed
- **Fee Collection**: Sustainable model for contract maintenance

## Getting Started

1. **Calculate Costs**: Use `calculate-batch-fee(recipient-count)` to preview fees
2. **Prepare Lists**: Create arrays of recipients and amounts
3. **Choose Method**: Select appropriate distribution type
4. **Execute Transfer**: Call the relevant batch function
5. **Track Results**: Use `get-batch-info()` to verify completion

## Limitations

- Maximum 50 recipients per batch
- Minimum transfer amount: 0.000001 STX
- Arrays must have matching lengths
- Contract can be paused for maintenance