# Urban Pluvial Flood Index

## Overview

The Urban Pluvial Flood Index is a parametric insurance system built on the Stacks blockchain using Clarity smart contracts. This system provides automated coverage for short-duration intense rainfall events and drainage exceedance, enabling rapid payouts when specific meteorological and hydrological thresholds are exceeded.

## Description

Parametric cover for short-duration intense rainfall and drainage exceedance.

Urban pluvial flooding occurs when intense rainfall overwhelms urban drainage systems, causing water to accumulate on streets and properties. Unlike traditional insurance that requires claims adjustment, this parametric system automatically triggers payouts based on objective, verifiable weather data.

## System Architecture

The system consists of three interconnected smart contracts:

### 1. QPE Oracle (`qpe-oracle.clar`)
**Purpose**: MRMS/NEXRAD QPE and nowcasts at sub-hourly cadence

This contract manages quantitative precipitation estimation (QPE) data from weather radar systems:
- Stores and validates rainfall measurements from MRMS (Multi-Radar/Multi-Sensor) and NEXRAD systems
- Provides sub-hourly precipitation data updates
- Maintains historical rainfall records for verification
- Implements access controls for authorized data providers

### 2. Runoff Thresholds (`runoff-thresholds.clar`)
**Purpose**: Return-period mapping for 5–60 min durations

This contract defines the critical rainfall thresholds that trigger insurance payouts:
- Maps rainfall intensities to return periods (e.g., 2-year, 5-year, 10-year events)
- Covers short-duration rainfall windows from 5 to 60 minutes
- Provides lookup functions for threshold exceedance determination
- Maintains configurable thresholds for different urban areas

### 3. Pluvial Payouts (`pluvial-payouts.clar`)
**Purpose**: Payouts when depth–duration exceeds design standards

This contract manages the insurance policy lifecycle and automated payouts:
- Allows users to purchase parametric flood coverage
- Monitors rainfall data against established thresholds
- Automatically calculates and distributes payouts when conditions are met
- Ensures fair and transparent claim processing without human intervention

## Key Features

- **Automated Payouts**: No claims adjustment needed - payouts trigger automatically when thresholds are exceeded
- **Objective Data**: Uses verifiable weather radar data from MRMS/NEXRAD systems
- **Rapid Response**: Sub-hourly data cadence enables fast payout processing
- **Transparent Logic**: All rules and thresholds are publicly verifiable on the blockchain
- **Parametric Design**: Coverage based on measurable weather parameters, not damage assessment

## Use Cases

- **Homeowners**: Protection against basement flooding and property damage from intense rainfall
- **Businesses**: Coverage for inventory damage and business interruption due to pluvial flooding
- **Municipalities**: Risk transfer for urban drainage system inadequacies
- **Infrastructure**: Protection for critical facilities in flood-prone urban areas

## Technical Implementation

Built using:
- **Blockchain**: Stacks blockchain
- **Smart Contract Language**: Clarity
- **Data Sources**: MRMS/NEXRAD weather radar systems
- **Update Frequency**: Sub-hourly (< 60 minutes)
- **Coverage Windows**: 5-60 minute rainfall durations

## Development

### Prerequisites
- Clarinet CLI
- Node.js and npm
- Git

### Setup
```bash
# Clone the repository
git clone <repository-url>
cd Urban-Pluvial-Flood-Index

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Project Structure
```
Urban-Pluvial-Flood-Index/
├── contracts/
│   ├── qpe-oracle.clar
│   ├── runoff-thresholds.clar
│   └── pluvial-payouts.clar
├── tests/
├── settings/
├── Clarinet.toml
├── package.json
└── README.md
```

## Contract Interactions

1. **Data Flow**: QPE Oracle receives rainfall data → Runoff Thresholds determines if exceedance occurred → Pluvial Payouts processes claims
2. **Policy Purchase**: Users purchase coverage by calling functions in the Pluvial Payouts contract
3. **Automated Triggers**: When rainfall exceeds thresholds, payouts are automatically calculated and distributed

## Benefits of Blockchain-Based Parametric Insurance

- **Trust**: Immutable smart contracts ensure consistent rule application
- **Speed**: Automated execution eliminates claims processing delays
- **Transparency**: All stakeholders can verify the logic and data
- **Cost Efficiency**: Reduced administrative overhead
- **Accessibility**: Easier access to flood insurance for underserved markets

## Roadmap

- [x] Initial contract development
- [ ] Integration with real-time weather data feeds
- [ ] User interface for policy management
- [ ] Multi-region threshold configurations
- [ ] Historical backtesting and optimization
- [ ] Regulatory compliance and audit

## Contributing

Contributions are welcome! Please follow the standard fork-and-pull-request workflow.

## License

This project is open source and available under the MIT License.

## Contact

For questions, suggestions, or collaboration opportunities, please open an issue in the repository.

---

**Disclaimer**: This is a demonstration project. Real-world deployment would require integration with licensed weather data providers, regulatory approval, and comprehensive risk modeling.
