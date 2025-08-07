# Synaptech Smart Contract

## Overview

Synaptech is a comprehensive blockchain-based portfolio management system built on the Stacks blockchain using Clarity smart contracts. It provides real-time cryptocurrency pricing, sophisticated fee calculation, reward program management, and detailed portfolio tracking for users managing diverse cryptocurrency holdings.

## Features

### 🔥 Core Functionality
- **Real-time Price Feeds**: Dynamic cryptocurrency pricing with timestamp tracking
- **Multi-tier Fee Structure**: Graduated fee calculation based on transaction volumes
- **Reward Programs**: Flexible reward system with approval workflows
- **Portfolio Tracking**: Comprehensive transaction history and balance management
- **Cross-token Conversion**: Built-in currency conversion utilities
- **Withdrawal Processing**: Secure fund withdrawal with validation

### 🛡️ Security Features
- **Access Control**: Admin-only functions with proper authorization
- **Input Validation**: Comprehensive parameter checking and sanitization
- **Error Handling**: Detailed error codes for all failure scenarios
- **Balance Verification**: Prevents unauthorized or excessive withdrawals

### 📊 Reporting & Analytics
- **Portfolio Reports**: Detailed financial summaries by time period
- **Net Balance Calculation**: Real-time balance after fees and rewards
- **Transaction History**: Complete audit trail of all user activities
- **Reward Tracking**: Monitor active and approved reward programs

## Contract Architecture

### Data Structures

#### Token Price Management
```clarity
token-prices: {
  symbol: string-ascii(10),
  current-price: uint (scaled by 1e8),
  price-timestamp: uint,
  is-available: bool
}
```

#### User Account System
```clarity
user-accounts: {
  total-fees: uint,
  total-withdrawals: uint,
  last-activity: uint,
  account-level: string-ascii(24),
  active-rewards: list of reward programs,
  portfolio-history: list of transactions
}
```

#### Fee Structure Configuration
```clarity
fee-structures: {
  tier-levels: list of fee tiers,
  base-token: string-ascii(10),
  last-updated: uint
}
```

### Error Codes

| Code | Name | Description |
|------|------|-------------|
| 100 | ERR-UNAUTHORIZED | Caller not authorized for this operation |
| 101 | ERR-INVALID-AMOUNT | Invalid or zero amount provided |
| 102 | ERR-PRICE-NOT-FOUND | Token price data unavailable |
| 103 | ERR-INSUFFICIENT-BALANCE | Insufficient funds for operation |
| 104 | ERR-PRICE-RANGE-ERROR | Price/percentage out of valid range |
| 105 | ERR-UNSUPPORTED-TOKEN | Token not in supported list |
| 106 | ERR-INVALID-REWARD-CODE | Invalid reward program code |
| 107 | ERR-WITHDRAWAL-DENIED | Withdrawal request rejected |
| 108 | ERR-INVALID-TIME-PERIOD | Invalid time period specified |
| 109 | ERR-TRANSFER-ERROR | Blockchain transfer failed |
| 110 | ERR-INVALID-INPUT | General input validation failure |

## Usage Guide

### For Administrators

#### Setting Up Token Prices
```clarity
;; Add a new supported token
(contract-call? .cryptovault add-supported-token "BTC")

;; Update token price (price scaled by 1e8)
(contract-call? .cryptovault update-token-price "BTC" u4500000000000)
```

#### Creating Reward Programs
```clarity
;; Create a new reward program
(contract-call? .cryptovault create-reward-program 
  "LOYALTY" 
  "Customer Loyalty Rewards" 
  u1000000 
  u5 
  true)
```

#### Processing Withdrawals
```clarity
;; Process user withdrawal
(contract-call? .cryptovault process-withdrawal 
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM 
  u500000 
  "STX")
```

### For Users

#### Enrolling in Reward Programs
```clarity
;; Enroll in a reward program
(contract-call? .cryptovault enroll-in-reward-program "LOYALTY" u50000)
```

#### Viewing Portfolio Data
```clarity
;; Get account information
(contract-call? .cryptovault get-user-account tx-sender)

;; Generate portfolio report
(contract-call? .cryptovault generate-portfolio-report tx-sender u30)

;; Check net balance
(contract-call? .cryptovault calculate-net-balance tx-sender)
```

#### Converting Between Tokens
```clarity
;; Convert 1 BTC to STX equivalent
(contract-call? .cryptovault convert-token-amount u100000000 "BTC" "STX")
```

## Deployment Instructions

### Prerequisites
- Stacks CLI installed
- Access to Stacks testnet/mainnet
- Sufficient STX for deployment costs

### Deployment Steps

1. **Prepare the environment**
   ```bash
   # Install Stacks CLI
   npm install -g @stacks/cli
   
   # Set up your wallet
   stx make_keychain -t
   ```

2. **Deploy the contract**
   ```bash
   # Deploy to testnet
   stx deploy_contract cryptovault cryptovault.clar \
     --network testnet \
     --private-key your_private_key
   ```

3. **Initialize the contract**
   ```clarity
   ;; Add initial supported tokens
   (contract-call? .cryptovault add-supported-token "STX")
   (contract-call? .cryptovault add-supported-token "BTC")
   (contract-call? .cryptovault add-supported-token "ETH")
   
   ;; Set initial prices
   (contract-call? .cryptovault update-token-price "STX" u100000000)
   (contract-call? .cryptovault update-token-price "BTC" u4500000000000)
   ```

## API Reference

### Read-Only Functions

#### `get-user-account (user principal)`
Returns complete user account information including balances, rewards, and history.

#### `get-token-price (symbol string-ascii)`
Retrieves current price data for a specific token.

#### `convert-token-amount (amount uint, source-token string-ascii, target-token string-ascii)`
Converts amounts between different supported cryptocurrencies.

#### `calculate-portfolio-fee (amount uint, structure-name string-ascii)`
Calculates fees using the specified tier structure.

### Public Functions

#### `enroll-in-reward-program (program-code string-ascii, reward-amount uint)`
Allows users to enroll in available reward programs.

#### `update-token-price (symbol string-ascii, price uint)` (Admin Only)
Updates the current price for a supported token.

#### `process-withdrawal (user principal, amount uint, token string-ascii)` (Admin Only)
Processes withdrawal requests for users.

## Testing

### Unit Testing
```bash
# Run Clarity tests
clarinet test
```

### Integration Testing
Test the contract on testnet before mainnet deployment:

```bash
# Test basic operations
stx call_contract_func cryptovault get-token-price STX \
  --network testnet
```

## Security Considerations

- **Access Control**: All administrative functions require contract owner authorization
- **Input Validation**: All user inputs are validated before processing
- **Balance Checks**: Withdrawal amounts are verified against user balances
- **Overflow Protection**: All arithmetic operations use safe math practices
- **State Consistency**: All state changes are atomic and consistent

## Contributing

1. Fork the repository
2. Create a feature branch
3. Add comprehensive tests
4. Submit a pull request with detailed description

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For issues and questions:
- Create an issue on GitHub
- Join our Discord community
- Check our documentation wiki

## Roadmap

### Phase 1 (Current)
- ✅ Core portfolio management
- ✅ Real-time pricing
- ✅ Reward programs
- ✅ Basic reporting

### Phase 2 
- 🔄 Advanced analytics dashboard
- 🔄 Multi-signature support
- 🔄 Automated reward distribution
- 🔄 Enhanced fee structures

### Phase 3 
- 📋 Cross-chain integration
- 📋 Governance token
- 📋 Liquidity mining
- 📋 Advanced DeFi integrations