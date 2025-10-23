# Blockchain-Based Fleet Management System

A blockchain platform for managing, tracking, and maintaining logistics fleets in real time, built on the Stacks blockchain using Clarity smart contracts.

## Overview

This system provides a decentralized solution for fleet management that ensures transparency, immutability, and real-time tracking of vehicle data and maintenance records. By leveraging blockchain technology, fleet operators can maintain verifiable records of vehicle registration, ownership, and service history.

## Features

### Fleet Registry
- Register and monitor fleet vehicles on-chain
- Track vehicle ownership and transfer history
- Store vehicle metadata including make, model, and identification numbers
- Maintain immutable records of all vehicle registrations

### Maintenance Management
- Record maintenance schedules and service history
- Track service dates, types, and costs
- Ensure compliance with maintenance requirements
- Provide verifiable proof of vehicle upkeep

## Smart Contracts

### fleet-registry.clar
Handles vehicle registration and fleet monitoring:
- Vehicle registration with unique identifiers
- Owner management and transfer capabilities
- Vehicle status tracking (active/inactive)
- Fleet-wide vehicle queries

### maintenance-contract.clar
Manages maintenance records and schedules:
- Log maintenance events with timestamps
- Track service providers and costs
- Schedule upcoming maintenance
- Generate maintenance history reports

## Technology Stack

- **Blockchain**: Stacks (Bitcoin-secured)
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet test suite with Vitest

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Git

### Installation

```bash
# Clone the repository
git clone https://github.com/Nikkijokz/blockchain-based-fleet-management-system.git

# Navigate to project directory
cd blockchain-based-fleet-management-system

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Start local development console
clarinet console
```

## Usage

### Registering a Vehicle

```clarity
(contract-call? .fleet-registry register-vehicle 
  u12345 
  "Toyota" 
  "Camry" 
  u2023
  "VIN123456789"
)
```

### Recording Maintenance

```clarity
(contract-call? .maintenance-contract log-maintenance
  u12345
  "Oil Change"
  u500
  "Service Center A"
)
```

## Project Structure

```
blockchain-based-fleet-management-system/
├── contracts/
│   ├── fleet-registry.clar
│   └── maintenance-contract.clar
├── tests/
│   ├── fleet-registry.test.ts
│   └── maintenance-contract.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Testing

The project includes comprehensive test suites for all contracts:

```bash
npm test
```

## Deployment

Deploy to different networks using Clarinet:

```bash
# Deploy to devnet
clarinet deployments generate --devnet

# Deploy to testnet
clarinet deployments generate --testnet
```

## Security Considerations

- All vehicle registrations are immutable once recorded
- Only authorized owners can update vehicle information
- Maintenance records cannot be altered after creation
- Access control implemented for sensitive operations

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests and ensure they pass
5. Submit a pull request

## License

MIT License

## Contact

For questions or support, please open an issue on GitHub.

## Acknowledgments

Built with Clarity and Clarinet by Hiro Systems
