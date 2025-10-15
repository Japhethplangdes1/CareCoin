# CareCoin - Tokenized Elderly Care Credits

## Overview

CareCoin is a blockchain-based solution that enables families to share elderly care responsibilities through a tokenized credit system. Family members earn CareCoin tokens by providing care services and can use these tokens to access care services when needed, creating a sustainable and equitable care-sharing network.

## System Architecture

The CareCoin system consists of two main smart contracts:

### 1. CareCoin Token Contract (`care-coin.clar`)
- **Token Management**: Issues, transfers, and manages CareCoin tokens
- **Balance Tracking**: Maintains token balances for all family members
- **Care Credit System**: Tokens represent care credits that can be earned and spent
- **Token Economics**: Fixed supply with controlled minting for care services

### 2. Care Management Contract (`care-management.clar`)
- **Family Registration**: Manages family member enrollment and profiles
- **Care Task Management**: Tracks care tasks, assignments, and completion
- **Credit Distribution**: Automatically distributes tokens based on care provided
- **Service Requests**: Handles care service requests and matching

## How It Works

### For Care Providers (Earning Credits)
1. **Register** as a family member in the care network
2. **Accept Care Tasks** available in the system
3. **Complete Care Services** such as:
   - Daily check-ins with elderly family members
   - Medical appointment accompaniment
   - Grocery shopping and errands
   - Household maintenance
   - Emergency response
4. **Receive CareCoin tokens** upon task completion verification

### For Care Recipients (Using Credits)
1. **Request Care Services** through the platform
2. **Spend CareCoin tokens** to access needed care
3. **Rate and Review** care providers
4. **Emergency Services** with priority token spending

### Family Network Benefits
- **Shared Responsibility**: Distribute care duties across family members
- **Incentivized Participation**: Token rewards encourage active participation
- **Quality Assurance**: Rating system ensures quality care
- **Emergency Support**: 24/7 availability through the token system
- **Transparency**: Blockchain provides transparent record of care provided

## Token Economics

- **Initial Supply**: 1,000,000 CareCoin tokens
- **Earning Rate**: Tokens earned based on care task complexity and duration
- **Spending Rate**: Tokens spent based on service type and urgency
- **Family Pool**: Each family maintains a shared token pool
- **Emergency Reserve**: Reserved tokens for urgent care needs

## Smart Contract Features

### Security Features
- **Access Control**: Only registered family members can participate
- **Task Verification**: Care tasks require completion verification
- **Emergency Protocols**: Special handling for urgent care situations
- **Audit Trail**: Complete blockchain record of all transactions

### Administrative Functions
- **Family Management**: Add/remove family members
- **Task Templates**: Pre-defined care task types
- **Credit Adjustment**: Admin functions for credit management
- **Reporting**: System usage and effectiveness tracking

## Getting Started

### Prerequisites
- Stacks wallet for blockchain interactions
- Family member registration
- Basic understanding of token-based systems

### Installation
1. Clone this repository
2. Install Clarinet: `npm install -g @hirosystems/clarinet`
3. Run tests: `clarinet test`
4. Deploy contracts: `clarinet deploy`

### Usage Examples

#### Registering a Family Member
```clarity
(contract-call? .care-management register-family-member 
  "John Doe" 
  "Son" 
  { phone: "555-1234", email: "john@email.com" })
```

#### Creating a Care Task
```clarity
(contract-call? .care-management create-care-task
  "Daily medication reminder"
  u50  ;; 50 CareCoin reward
  u7   ;; 7 day duration
)
```

#### Transferring Care Credits
```clarity
(contract-call? .care-coin transfer
  u100  ;; 100 CareCoin
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; recipient
)
```

## Development

### Project Structure
```
CareCoin/
├── contracts/
│   ├── care-coin.clar          # Token contract
│   └── care-management.clar     # Care management contract
├── tests/
│   ├── care-coin_test.ts        # Token contract tests
│   └── care-management_test.ts  # Management contract tests
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
└── README.md
```

### Testing
Run the complete test suite:
```bash
clarinet test
```

Check contract syntax:
```bash
clarinet check
```

### Deployment
Deploy to different networks using Clarinet configuration files in the `settings/` directory.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions or support, please contact the development team or create an issue in this repository.

---

**CareCoin** - Making family care collaborative, sustainable, and rewarding through blockchain technology.