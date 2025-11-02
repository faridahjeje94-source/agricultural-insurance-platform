# Agricultural Insurance Platform

## Overview

Parametric crop insurance platform using weather data, satellite imagery, and IoT sensors to automatically trigger payouts for farmers during adverse conditions. This blockchain-based solution provides transparent, automated insurance without traditional claim processes.

## Features

### Core Functionality
- **Policy Registration**: Farmers register their farms and insurance policies
- **Weather Monitoring**: Continuous monitoring of weather conditions via oracles
- **Crop Damage Verification**: Automated damage assessment using parametric triggers
- **Automatic Payouts**: Instant payouts when conditions meet policy thresholds
- **Insurance Pool Management**: Manage collective insurance funds

### Smart Contract Capabilities
- Farm and policy registration
- Premium collection and pool management
- Weather data integration via oracles
- Automated claim verification
- Instant payout processing
- Policy renewal and cancellation

## Technical Architecture

### Smart Contracts
- **crop-insurance-handler**: Manages farm policies, weather monitoring, damage verification, payout calculations, and insurance pool operations

### Data Management
- Farm property records
- Policy terms and coverage
- Weather event tracking
- Claim history
- Insurance pool balances

## Getting Started

### Installation

```bash
git clone https://github.com/faridahjeje94-source/agricultural-insurance-platform.git
cd agricultural-insurance-platform
clarinet check
npm test
```

## Contract Functions

### Policy Management
- `register-farm-policy`: Register new insurance policy
- `renew-policy`: Extend existing policy
- `cancel-policy`: Terminate policy early

### Claims & Payouts
- `submit-weather-data`: Oracle submits weather conditions
- `verify-crop-damage`: Assess damage automatically
- `process-automatic-payout`: Trigger instant payment
- `calculate-payout-amount`: Compute compensation

### Pool Management
- `contribute-to-pool`: Add funds to insurance reserve
- `get-pool-balance`: Check available funds
- `withdraw-from-pool`: Remove funds (admin only)

## Benefits

- **Speed**: Instant payouts without lengthy claims
- **Transparency**: All transactions on blockchain
- **Fairness**: Parametric triggers eliminate disputes
- **Accessibility**: Affordable for smallholder farmers
- **Trust**: Automated, tamper-proof process

## License

MIT License

---

Built with Clarity on Stacks blockchain
