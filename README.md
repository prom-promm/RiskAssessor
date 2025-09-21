# RiskAssessor

RiskAssessor is an address reputation system smart contract for financial risk assessment accuracy scoring on the Stacks blockchain. The contract provides a comprehensive framework for tracking address reputations, managing risk scores, and validating the accuracy of risk assessments made by participants.

## Features

- **Address Reputation Management**: Track and maintain reputation scores for blockchain addresses
- **Risk Assessment System**: Submit and validate risk predictions with accuracy scoring
- **Multi-level Risk Categories**: Five-tier risk classification system (Very Low to Very High)
- **Accuracy Tracking**: Calculate and track assessment accuracy to build assessor credibility
- **Administrative Controls**: Secure admin functions for address verification and risk score updates
- **Historical Assessment Data**: Complete audit trail of all risk assessments and outcomes
- **Verified Assessor System**: Whitelist mechanism for trusted assessment providers

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 2
- **Epoch**: 2.5

### Risk Levels

| Level | Value | Score Range | Description |
|-------|-------|-------------|-------------|
| Very Low | 1 | 0-20 | Minimal risk |
| Low | 2 | 21-40 | Low risk |
| Medium | 3 | 41-60 | Moderate risk |
| High | 4 | 61-80 | High risk |
| Very High | 5 | 81-100 | Maximum risk |

### Score Ranges

- **Risk Score**: 0-100 (higher = more risky)
- **Reputation Score**: 0-100 (higher = better reputation)
- **Accuracy Threshold**: 70+ considered accurate assessment

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Stacks smart contract development toolkit
- [Node.js](https://nodejs.org/) (version 14 or higher)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd RiskAssessor
```

2. Install Clarinet (if not already installed):
```bash
npm install -g @hirosystems/clarinet
```

3. Initialize the project:
```bash
cd RiskAssessor_contract
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Usage Examples

### Initialize an Address

Only the contract administrator can initialize new addresses:

```clarity
(contract-call? .RiskAssessor initialize-address 'SP1234567890ABCDEF...)
```

### Submit Risk Assessment

Any user can submit risk assessments for initialized addresses:

```clarity
;; Submit assessment with risk level 3 (Medium)
(contract-call? .RiskAssessor submit-assessment 'SP1234567890ABCDEF... u3)
```

### Validate Assessment Outcome

Administrators can validate actual outcomes to calculate accuracy:

```clarity
(contract-call? .RiskAssessor validate-assessment-outcome
  'ASSESSOR_ADDRESS
  'TARGET_ADDRESS
  u1  ;; assessment-id
  u2  ;; actual outcome (Low risk)
)
```

### Query Address Reputation

```clarity
(contract-call? .RiskAssessor get-address-reputation 'SP1234567890ABCDEF...)
```

### Get Risk Assessment Summary

```clarity
(contract-call? .RiskAssessor get-risk-assessment 'SP1234567890ABCDEF...)
```

## Contract Functions

### Public Functions

#### Administrative Functions
- `initialize-address(address: principal)` - Initialize a new address in the system
- `update-risk-score(address: principal, new-risk-score: uint)` - Update address risk score
- `verify-address(address: principal)` - Mark an address as verified
- `set-verified-assessor(assessor: principal, verified: bool)` - Manage verified assessors
- `validate-assessment-outcome(assessor, target, assessment-id, actual-outcome)` - Validate assessment accuracy

#### User Functions
- `submit-assessment(target: principal, predicted-risk: uint)` - Submit risk assessment

### Read-Only Functions

- `get-address-reputation(address: principal)` - Retrieve address reputation data
- `get-assessment(assessor, target, assessment-id)` - Get specific assessment details
- `get-assessor-counter(assessor: principal)` - Get assessor's assessment count
- `is-verified-assessor(assessor: principal)` - Check if assessor is verified
- `get-contract-stats()` - Get overall contract statistics
- `get-risk-level(risk-score: uint)` - Convert numeric score to risk level
- `get-risk-assessment(address: principal)` - Get comprehensive risk summary

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR_UNAUTHORIZED | Unauthorized access attempt |
| 101 | ERR_INVALID_SCORE | Invalid score value provided |
| 102 | ERR_ADDRESS_NOT_FOUND | Address not found in system |
| 103 | ERR_INVALID_ASSESSMENT | Invalid assessment parameters |
| 104 | ERR_ALREADY_EXISTS | Address already exists |

## Data Structures

### Address Reputation
```clarity
{
  risk-score: uint,           ;; 0-100 risk score
  reputation-score: uint,     ;; 0-100 reputation score
  total-assessments: uint,    ;; Total assessments made
  accurate-assessments: uint, ;; Number of accurate assessments
  last-updated: uint,         ;; Block height of last update
  is-verified: bool          ;; Admin verification status
}
```

### Assessment History
```clarity
{
  predicted-risk: uint,              ;; Predicted risk level (1-5)
  actual-outcome: (optional uint),   ;; Actual outcome (set later)
  timestamp: uint,                   ;; Block height of assessment
  accuracy-score: (optional uint),   ;; Calculated accuracy (0-100)
  is-validated: bool                 ;; Validation status
}
```

## Deployment Guide

### Testnet Deployment

1. Configure your Clarinet.toml for testnet:
```toml
[network]
name = "testnet"
```

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Update configuration for mainnet:
```toml
[network]
name = "mainnet"
```

2. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

**Note**: Ensure you have sufficient STX tokens for deployment fees and thoroughly test on testnet before mainnet deployment.

## Security Notes

### Access Control
- **Administrative Functions**: Only the contract owner can execute administrative functions
- **Assessment Validation**: Only admins can validate assessment outcomes
- **Self-Assessment Prevention**: Users cannot assess their own addresses

### Data Integrity
- **Score Validation**: All scores are validated within acceptable ranges (0-100)
- **Risk Level Validation**: Risk predictions must be within valid range (1-5)
- **Timestamp Tracking**: All actions are timestamped with block heights for auditability

### Best Practices
1. **Regular Validation**: Ensure assessment outcomes are validated promptly for accurate reputation scoring
2. **Verified Assessors**: Use the verified assessor system for trusted assessment sources
3. **Monitor Statistics**: Regularly check contract statistics for system health
4. **Access Management**: Carefully manage administrative privileges

### Limitations
- Contract owner has significant control over the system
- Assessment accuracy depends on timely and honest outcome validation
- Reputation scores can be gamed if assessment validation is not properly managed

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Submit a pull request

## Support

For questions, issues, or contributions, please open an issue in the repository or contact the development team.