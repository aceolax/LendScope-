# LendScope 🔭

**Event-Driven Lending Observatory - A Comprehensive DeFi Lending Protocol**

LendScope is a sophisticated decentralized lending platform built on the Stacks blockchain using Clarity smart contracts. It implements an innovative observer pattern that provides comprehensive event notifications, real-time market monitoring, and advanced risk management capabilities.

## 🌟 Key Features

### 📊 **Observatory Architecture**
- **Real-time Market Monitoring**: Continuous observation of liquidity, debt, and market efficiency
- **Event-Driven Notifications**: Comprehensive event tracking for all protocol interactions
- **Growth Factor Calculations**: Dynamic interest accrual based on time-weighted rates

### 💰 **Core Lending Functions**
- **Liquidity Provision**: Earn yield by providing liquidity to the protocol
- **Collateralized Borrowing**: Secure loans against deposited collateral
- **Automated Interest**: Dynamic interest rates based on market utilization
- **Health Monitoring**: Continuous position health tracking

### ⚡ **Advanced Risk Management**
- **Dynamic Health Checks**: Real-time collateralization ratio monitoring
- **Liquidation Engine**: Automated liquidation of unhealthy positions
- **Configurable Parameters**: Admin-controlled risk parameters
- **Security Events**: Comprehensive risk event logging

## 🔧 Technical Overview

### Smart Contract Architecture

The protocol is built around several key components:

- **Observable Market State**: Real-time tracking of total liquidity and debt
- **Participant Observations**: Individual position tracking with event histories
- **Rate Calculations**: Dynamic interest rate model based on utilization
- **Event System**: Comprehensive notification and logging system

### Interest Rate Model

LendScope uses a sophisticated three-tier interest rate model:

1. **Base Rate**: Fixed minimum interest rate (default: 2%)
2. **Linear Rate**: Gradual increase up to efficiency point (default: 10% at 80% utilization)
3. **Exponential Rate**: Steep increase beyond efficiency point (default: 60% maximum)

### Risk Parameters

- **Health Threshold**: Minimum collateralization ratio (default: 75%)
- **Liquidation Bonus**: Incentive for liquidators (default: 10%)
- **Treasury Allocation**: Protocol fee (default: 10%)

## 🚀 Getting Started

### Prerequisites

- Stacks blockchain node or testnet access
- Clarity development environment
- STX tokens for transactions

### Deployment

1. **Initialize the Observatory**:
   ```clarity
   (contract-call? .lendscope initialize-observatory-state)
   ```

2. **Configure Rate Parameters** (Admin only):
   ```clarity
   (contract-call? .lendscope reconfigure-rate-observations u20000 u100000 u600000 u800000)
   ```

3. **Set Risk Parameters** (Admin only):
   ```clarity
   (contract-call? .lendscope reconfigure-risk-observations u750000 u100000 u100000)
   ```

## 💡 Usage Examples

### For Liquidity Providers

**Provide Liquidity**:
```clarity
;; Provide 1000 STX to earn yield
(contract-call? .lendscope observe-liquidity-provision u1000000000)
```

**Check Your Balance**:
```clarity
;; View your current liquidity balance (including accrued interest)
(contract-call? .lendscope observe-participant-liquidity tx-sender)
```

**Withdraw Liquidity**:
```clarity
;; Withdraw 500 STX plus earned interest
(contract-call? .lendscope observe-liquidity-withdrawal u500000000)
```

### For Borrowers

**Deposit Collateral**:
```clarity
;; Deposit 2000 STX as collateral
(contract-call? .lendscope observe-collateral-deposit u2000000000)
```

**Borrow Against Collateral**:
```clarity
;; Borrow 1000 STX (assuming sufficient collateral)
(contract-call? .lendscope observe-debt-creation u1000000000)
```

**Repay Loan**:
```clarity
;; Repay 500 STX of outstanding debt
(contract-call? .lendscope observe-debt-repayment u500000000)
```

**Check Position Health**:
```clarity
;; Check if your position is healthy
(contract-call? .lendscope observe-participant-health tx-sender)
```

### For Liquidators

**Liquidate Unhealthy Position**:
```clarity
;; Liquidate an unhealthy position for profit
(contract-call? .lendscope observe-liquidation-event 'SP1ABC...XYZ u500000000)
```

## 📈 Monitoring & Analytics

### Market Data

```clarity
;; Get comprehensive market overview
(contract-call? .lendscope get-market-observation-summary)

;; Check current market efficiency
(contract-call? .lendscope observe-market-efficiency)

;; View current borrowing rate
(contract-call? .lendscope observe-debt-cost-rate)

;; View current lending yield
(contract-call? .lendscope observe-liquidity-yield-rate)
```

### Event Tracking

```clarity
;; View liquidity events for a participant
(contract-call? .lendscope get-participant-liquidity-events 'SP1ABC...XYZ)

;; View debt events for a participant
(contract-call? .lendscope get-participant-debt-events 'SP1ABC...XYZ)

;; View risk events for a participant
(contract-call? .lendscope get-participant-risk-events 'SP1ABC...XYZ)

;; Check participant activity status
(contract-call? .lendscope get-participant-activity-status 'SP1ABC...XYZ)
```

## 🛡️ Security Features

- **Access Control**: Admin-only functions for parameter updates
- **Health Validation**: Continuous position health monitoring
- **Event Logging**: Comprehensive audit trail for all actions
- **Growth Factor Protection**: Time-weighted interest calculations prevent manipulation
- **Liquidation Safeguards**: Multiple validation checks before liquidation

## 🔄 Event Types

The protocol tracks various event types:

### Liquidity Events
- `LIQUIDITY_PROVIDED`
- `LIQUIDITY_WITHDRAWN`

### Debt Events
- `DEBT_CREATED`
- `DEBT_REPAID`
- `POSITION_LIQUIDATED`

### Risk Events
- `COLLATERAL_DEPOSITED`
- `COLLATERAL_WITHDRAWN`
- `HEALTH_CHECK_PASSED`
- `NO_DEBT_POSITION`
- `COLLATERAL_SEIZED`

## ⚙️ Configuration

### Rate Parameters
- `observed-base-rate`: Base interest rate
- `observed-linear-rate`: Linear component rate
- `observed-exponential-rate`: Exponential component rate
- `observed-efficiency-point`: Utilization threshold for rate model

### Risk Parameters
- `observed-health-threshold`: Minimum collateralization ratio
- `observed-liquidation-bonus`: Liquidator incentive
- `observed-treasury-allocation`: Protocol fee percentage

## 🤝 Contributing

We welcome contributions to LendScope! Please follow these steps:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Submit a pull request

## ⚠️ Disclaimer

LendScope is experimental DeFi software. Use at your own risk. Always conduct thorough testing before using in production environments. The protocol may contain bugs or vulnerabilities despite extensive testing.
