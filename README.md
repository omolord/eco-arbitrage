# Eco-Arbitrage

A Clarity smart contract for identifying and executing arbitrage opportunities across different carbon credit markets on the Stacks blockchain.

## Overview

Eco-Arbitrage enables automated arbitrage trading of carbon credits across multiple markets. The contract tracks market prices, liquidity, and facilitates profitable trades by buying low from one market and selling high to another, contributing to market efficiency in the carbon credit ecosystem.

## Features

- **Multi-Market Management**: Add and manage multiple carbon credit markets with independent pricing and liquidity
- **Arbitrage Opportunity Detection**: Automated identification of profitable arbitrage opportunities between markets
- **Profitability Validation**: Built-in 5% minimum profit threshold to ensure meaningful arbitrage execution
- **Real-time Price Updates**: Dynamic market price adjustments to reflect market conditions
- **Liquidity Tracking**: Monitor and manage market liquidity to prevent overtrading
- **Execution History**: Complete audit trail of all arbitrage transactions
- **Contract Governance**: Owner-controlled contract pause mechanism for emergency situations
- **Performance Metrics**: Track total volume, profits, and market statistics

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (Version 3)
- **Epoch**: Latest
- **Contract Name**: eco-arbitrage
- **Minimum Profit Threshold**: 5%

### Data Structures

**Markets Map**
- Market ID (uint) -> Market Details
  - name: ASCII string (max 50 characters)
  - price-per-credit: uint
  - liquidity: uint
  - active: bool

**Arbitrage History Map**
- History ID (uint) -> Execution Details
  - executor: principal
  - buy-market: uint
  - sell-market: uint
  - volume: uint
  - profit: uint
  - block-height: uint

### Error Codes

- `ERR_UNAUTHORIZED (u100)`: Caller is not authorized to perform this action
- `ERR_MARKET_NOT_FOUND (u101)`: Market does not exist or is inactive
- `ERR_INSUFFICIENT_LIQUIDITY (u102)`: Market lacks sufficient liquidity for the trade
- `ERR_INVALID_PRICE (u103)`: Price must be greater than zero
- `ERR_ARBITRAGE_NOT_PROFITABLE (u104)`: Arbitrage does not meet minimum profit threshold
- `ERR_TRADE_FAILED (u105)`: Trade execution failed
- `ERR_MARKET_ALREADY_EXISTS (u106)`: Market ID already in use

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed on your system
- Node.js (v14 or higher)
- A Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd eco-arbitrage
```

2. Navigate to the contract directory:
```bash
cd eco-arbitrage_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Adding a New Market

```clarity
;; Add a carbon credit market with name, price per credit, and initial liquidity
(contract-call? .eco-arbitrage add-market "EU-ETS" u100 u10000)
;; Returns: (ok u0) - Market ID 0 created
```

### Updating Market Price

```clarity
;; Update market price to reflect market changes
(contract-call? .eco-arbitrage update-market-price u0 u120)
;; Returns: (ok true)
```

### Identifying Arbitrage Opportunities

```clarity
;; Check for arbitrage opportunity between two markets
(contract-call? .eco-arbitrage identify-opportunity u0 u1)
;; Returns: {buy-market: u0, sell-market: u1, price-difference: u20, profit-percentage: u20, profitable: true}
```

### Checking Profitability

```clarity
;; Check if arbitrage would be profitable for a specific volume
(contract-call? .eco-arbitrage check-profitability u0 u1 u100)
;; Returns: {profitable: true, potential-profit: u2000, profit-percentage: u20}
```

### Executing Arbitrage

```clarity
;; Execute arbitrage trade: buy from market 0, sell to market 1, volume 100
(contract-call? .eco-arbitrage execute-arbitrage u0 u1 u100)
;; Returns: {profit: u2000, profit-percentage: u20, buy-cost: u10000, sell-revenue: u12000}
```

### Querying Market Information

```clarity
;; Get market details
(contract-call? .eco-arbitrage get-market u0)

;; Get contract statistics
(contract-call? .eco-arbitrage get-contract-stats)

;; Get arbitrage history
(contract-call? .eco-arbitrage get-arbitrage-history u0)
```

## Contract Functions Documentation

### Public Functions (Owner Only)

#### `add-market`
```clarity
(define-public (add-market (name (string-ascii 50)) (price-per-credit uint) (liquidity uint)))
```
Creates a new carbon credit market. Only callable by contract owner.

**Parameters:**
- `name`: Market identifier (max 50 characters)
- `price-per-credit`: Initial price per carbon credit
- `liquidity`: Initial market liquidity

**Returns:** Market ID (uint)

#### `update-market-price`
```clarity
(define-public (update-market-price (market-id uint) (new-price uint)))
```
Updates the price per credit for a specific market.

**Parameters:**
- `market-id`: ID of the market to update
- `new-price`: New price per credit (must be > 0)

**Returns:** `(ok true)` on success

#### `update-market-liquidity`
```clarity
(define-public (update-market-liquidity (market-id uint) (new-liquidity uint)))
```
Updates the liquidity for a specific market.

**Parameters:**
- `market-id`: ID of the market to update
- `new-liquidity`: New liquidity amount

**Returns:** `(ok true)` on success

#### `toggle-market-status`
```clarity
(define-public (toggle-market-status (market-id uint)))
```
Activates or deactivates a market.

**Parameters:**
- `market-id`: ID of the market to toggle

**Returns:** `(ok true)` on success

#### `toggle-contract-pause`
```clarity
(define-public (toggle-contract-pause))
```
Pauses or unpauses the contract, preventing or allowing arbitrage execution.

**Returns:** Current pause status (bool)

### Public Functions (All Users)

#### `execute-arbitrage`
```clarity
(define-public (execute-arbitrage (buy-market-id uint) (sell-market-id uint) (volume uint)))
```
Executes an arbitrage trade between two markets.

**Parameters:**
- `buy-market-id`: Market to buy credits from (lower price)
- `sell-market-id`: Market to sell credits to (higher price)
- `volume`: Number of credits to trade

**Returns:** Trade details including profit, profit percentage, costs, and revenue

**Requirements:**
- Both markets must be active
- Sufficient liquidity in both markets
- Profit percentage must meet minimum threshold (5%)
- Contract must not be paused

#### `identify-opportunity`
```clarity
(define-public (identify-opportunity (market-a uint) (market-b uint)))
```
Analyzes two markets to identify potential arbitrage opportunities.

**Parameters:**
- `market-a`: First market ID
- `market-b`: Second market ID

**Returns:** Opportunity details including optimal buy/sell markets, price difference, and profitability

### Read-Only Functions

#### `get-market`
```clarity
(define-read-only (get-market (market-id uint)))
```
Retrieves market information.

#### `get-total-markets`
```clarity
(define-read-only (get-total-markets))
```
Returns the total number of markets registered.

#### `get-contract-stats`
```clarity
(define-read-only (get-contract-stats))
```
Returns contract-wide statistics including total markets, arbitrage volume, and total profits.

#### `get-arbitrage-history`
```clarity
(define-read-only (get-arbitrage-history (history-id uint)))
```
Retrieves details of a specific arbitrage execution.

#### `check-profitability`
```clarity
(define-read-only (check-profitability (market-a uint) (market-b uint) (volume uint)))
```
Calculates potential profit for a proposed arbitrage trade without executing it.

#### `get-user-market-balance`
```clarity
(define-read-only (get-user-market-balance (user principal) (market-id uint)))
```
Retrieves a user's balance in a specific market.

#### `is-contract-paused`
```clarity
(define-read-only (is-contract-paused))
```
Returns whether the contract is currently paused.

## Deployment Guide

### Local Development (Devnet)

1. Start a local Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .eco-arbitrage add-market "Test-Market" u100 u1000)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet deployments check --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`

2. Ensure thorough testing on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract on explorer:
```
https://explorer.stacks.co/txid/<transaction-id>
```

## Security Notes

### Access Control

- **Owner Privileges**: Only the contract owner (deployer) can:
  - Add new markets
  - Update market prices and liquidity
  - Toggle market active status
  - Pause/unpause the contract

- **User Permissions**: All users can:
  - Execute arbitrage trades (when contract is not paused)
  - Query market information
  - Identify arbitrage opportunities

### Risk Considerations

1. **Price Oracle Dependency**: This contract relies on manual price updates by the owner. In production, integrate with reliable price oracles.

2. **Liquidity Management**: Markets require sufficient liquidity. Monitor and update liquidity regularly to prevent execution failures.

3. **Minimum Profit Threshold**: The 5% threshold prevents unprofitable trades but may miss smaller opportunities. Adjust based on market conditions.

4. **Front-running**: On-chain arbitrage execution is visible before confirmation, potentially subject to front-running attacks.

5. **Contract Pause**: The owner can pause the contract in emergencies, temporarily preventing arbitrage execution.

### Best Practices

- Always use `identify-opportunity` and `check-profitability` before executing arbitrage
- Monitor market liquidity to ensure sufficient depth
- Verify both markets are active before attempting trades
- Start with small volumes to test market behavior
- Implement additional security measures for mainnet deployment
- Consider implementing time locks or multi-signature controls for owner functions
- Audit the contract thoroughly before mainnet deployment
- Monitor gas costs and optimize transaction batching

### Audit Recommendations

Before production use, consider:
- Professional smart contract security audit
- Extensive testing across various market conditions
- Integration of decentralized price oracles
- Implementation of circuit breakers for abnormal market conditions
- Rate limiting for arbitrage execution
- Enhanced access control mechanisms

## Contract Architecture

The contract employs a modular design with clear separation of concerns:

1. **Market Management Layer**: Handles market creation, updates, and status
2. **Arbitrage Detection Layer**: Identifies profitable opportunities
3. **Execution Layer**: Validates and executes arbitrage trades
4. **Audit Layer**: Records all transactions for transparency
5. **Query Layer**: Provides read-only access to contract state

## Contributing

Contributions are welcome! Please ensure:
- Code follows Clarity best practices
- All functions include proper error handling
- Changes are tested thoroughly
- Documentation is updated accordingly

## License

This project is provided as-is for educational and development purposes. Review and audit thoroughly before any production use.

## Support

For issues, questions, or contributions, please open an issue in the repository.

---

**Note**: This smart contract is designed for demonstration and development purposes. Conduct thorough testing and security audits before deploying to mainnet or handling real value.
