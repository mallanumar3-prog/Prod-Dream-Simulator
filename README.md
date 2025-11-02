# Prod-Dream-Simulator

> Runs your system's nightmares at 3 a.m. so you don't have to.

## Overview

The Prod-Dream-Simulator is a Clarity-based smart contract system designed to predict and manage production system failures before they occur. This innovative blockchain solution combines chaos engineering principles with automated incident response, enabling proactive system monitoring and intelligent postmortem generation.

## Features

### 🔮 Chaos Precognition
The chaos-precognition contract provides predictive analytics for system outages, allowing you to:
- Register and track potential failure scenarios
- Assign severity levels to predicted incidents
- Monitor prediction accuracy and outcomes
- Maintain a comprehensive audit trail of system health events

### 📝 Apology Generator
The apology-generator contract automates incident response documentation:
- Generate professional postmortem reports
- Track incident history with timestamps
- Manage incident status (draft, published, archived)
- Store detailed root cause analysis and resolution steps

## Smart Contracts

### chaos-precognition.clar
Predicts outages before they aspire to happen. This contract manages a registry of potential system failures, tracks their probability and severity, and records actual outcomes for continuous improvement of prediction accuracy.

### apology-generator.clar
Drafts heartfelt postmortems with tasteful ASCII art. This contract handles the creation and management of incident reports, including automated formatting, version control, and categorization of postmortem documents.

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest

## Project Structure

```
Prod-Dream-Simulator/
├── contracts/
│   ├── chaos-precognition.clar
│   └── apology-generator.clar
├── tests/
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm

### Installation

```bash
# Clone the repository
git clone https://github.com/mallanumar3-prog/Prod-Dream-Simulator.git

# Navigate to project directory
cd Prod-Dream-Simulator

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Start local console
clarinet console
```

## Usage

### Chaos Precognition

Register a new prediction:
```clarity
(contract-call? .chaos-precognition register-prediction 
  "Database connection pool exhaustion" 
  u85 
  u5)
```

### Apology Generator

Create a postmortem:
```clarity
(contract-call? .apology-generator create-postmortem 
  "Database Outage - 2024-03-15" 
  "Connection pool exhausted due to unclosed connections" 
  "Implemented connection pool monitoring and auto-scaling")
```

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

MIT License

## Contact

Project maintained by mallanumar3-prog

---

*Remember: The best outage is the one that never happens. The second best is the one with a great postmortem.*
