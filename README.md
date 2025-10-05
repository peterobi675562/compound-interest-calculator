# Compound Interest Calculator

A sophisticated smart contract system for calculating compound interest on-chain using advanced financial mathematics.

## Overview

This project implements a comprehensive compound interest calculation system using Clarity smart contracts on the Stacks blockchain. The system provides accurate, efficient, and gas-optimized financial computations for decentralized finance (DeFi) applications.

## Features

### Core Functionality
- **Compound Interest Calculations**: Precise compound interest calculations using the formula A = P(1 + r)^n
- **Configurable Parameters**: Flexible interest rates, compounding periods, and principal amounts
- **Mathematical Library**: Reusable mathematical functions for various financial calculations
- **Precision Handling**: 6-decimal place precision to ensure accuracy in financial computations
- **Error Handling**: Comprehensive validation and error management

### Smart Contract Architecture

#### 1. Interest Computation Engine (`interest-computation-engine.clar`)
The main contract that orchestrates compound interest calculations with:
- Principal amount management
- Interest rate configuration
- Compounding period handling
- Result computation and storage

#### 2. Financial Math Library (`financial-math-library.clar`)
A utility library providing:
- Power function calculations using exponentiation by squaring
- Compound factor computation
- Simple and compound interest formulas
- Present value calculations
- Mathematical precision handling

## Technical Specifications

### Precision
- Uses 6-decimal place precision (1,000,000 base units)
- Interest rates specified in basis points (e.g., 500 = 5%)
- Supports rates up to 1000% and periods up to 1000

### Error Handling
- `ERR-INVALID-AMOUNT`: Invalid principal or amount values
- `ERR-INVALID-RATE`: Invalid interest rate parameters
- `ERR-INVALID-PERIODS`: Invalid time period specifications
- `ERR-OVERFLOW`: Mathematical overflow protection

## Usage Examples

### Basic Compound Interest Calculation
```clarity
;; Calculate compound interest on 1000 STX at 5% for 12 periods
(contract-call? .interest-computation-engine calculate-compound-interest u1000000000 u500 u12)
```

### Present Value Calculation
```clarity
;; Calculate present value of 1500 STX at 8% over 5 periods  
(contract-call? .financial-math-library present-value u1500000000 u800 u5)
```

## Mathematical Formulas

### Compound Interest
```
A = P(1 + r)^n
Where:
- A = Final amount
- P = Principal amount
- r = Interest rate per period
- n = Number of periods
```

### Present Value
```
PV = FV / (1 + r)^n
Where:
- PV = Present value
- FV = Future value
- r = Discount rate
- n = Number of periods
```

## Installation & Development

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Stacks smart contract development tool
- Node.js (v14 or higher)
- Git

### Setup
```bash
# Clone the repository
git clone [repository-url]
cd compound-interest-calculator

# Install dependencies
npm install

# Run tests
npm test

# Check contract syntax
clarinet check
```

### Testing
The project includes comprehensive test suites covering:
- Mathematical accuracy verification
- Edge case handling
- Error condition validation
- Gas optimization testing

## Security Considerations

- **Input Validation**: All inputs are thoroughly validated before processing
- **Overflow Protection**: Mathematical operations include overflow checks
- **Precision Loss**: Careful handling of decimal operations to minimize precision loss
- **Access Control**: Appropriate access controls for sensitive operations

## Gas Optimization

- Efficient exponentiation using binary exponentiation algorithm
- Minimized storage operations
- Optimized mathematical operations for reduced computational costs

## Roadmap

- [ ] Integration with DeFi protocols
- [ ] Additional financial calculation functions
- [ ] Multi-token support
- [ ] Governance token implementation
- [ ] Advanced yield farming calculations

## Contributing

Contributions are welcome! Please read our contributing guidelines and submit pull requests for any improvements.

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions, issues, or support, please open an issue on the GitHub repository.

---

**Built with ❤️ using Clarity and Stacks blockchain technology**