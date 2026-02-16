# Deployment Panic Intensity Monitor

A Clarity smart contract system that gamifies and tracks deployment anxiety metrics in software development teams.

## Overview

The Deployment Panic Intensity Monitor is a blockchain-based system that correlates developer confidence with production disaster outcomes. This project uses two interconnected smart contracts to create a transparent, immutable record of deployment risks and rollback performance.

## Problem Statement

Software teams often face the "Friday Evening Deploy Curse" - the phenomenon where late-week deployments correlate with weekend-ruining incidents. Additionally, there's no standardized way to track the relationship between developer confidence ("works on my machine") and actual production outcomes.

## Solution

This system provides:

1. **Risk Assessment**: Quantifies deployment risk based on timing, confidence levels, and historical data
2. **Performance Tracking**: Creates competitive leaderboards for rollback response times
3. **Data-Driven Insights**: Builds an immutable history of deployment patterns and outcomes

## Smart Contracts

### 1. Friday Evening Deploy Risk Calculator

Predicts the probability of deployment failures based on:
- Day of week and time of deployment
- Developer confidence rating (1-10 scale)
- Historical success/failure rates
- Code change magnitude

**Key Features:**
- Risk score calculation (0-100%)
- Deployment attempt tracking
- Success/failure outcome recording
- Historical analytics

### 2. Rollback Speedrun Leaderboard

Tracks and ranks rollback performance metrics:
- Time from deployment to rollback detection
- Time from detection to complete rollback
- Total incident duration
- Personal best records
- Team rankings

**Key Features:**
- Timestamped rollback events
- Personal record tracking
- Global leaderboard
- Achievement system

## Technical Architecture

### Data Structures

**Deployment Records:**
- Deployer principal
- Timestamp
- Risk score
- Confidence rating
- Outcome status
- Deployment metadata

**Rollback Records:**
- Incident ID
- Detection timestamp
- Rollback completion timestamp
- Duration metrics
- Deployer principal

### Core Functions

**Risk Calculator:**
- `calculate-deployment-risk`
- `record-deployment-attempt`
- `update-deployment-outcome`
- `get-risk-statistics`
- `get-deployment-history`

**Speedrun Leaderboard:**
- `start-rollback-timer`
- `complete-rollback`
- `get-personal-best`
- `get-leaderboard`
- `get-rollback-stats`

## Use Cases

### For Development Teams
- Make data-driven deployment scheduling decisions
- Identify high-risk deployment patterns
- Gamify incident response with friendly competition

### For Engineering Managers
- Track team deployment health metrics
- Identify training opportunities
- Measure incident response improvements

### For Platform Engineers
- Analyze deployment risk factors
- Optimize deployment windows
- Build predictive models for failure rates

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for contract deployment

### Installation

```bash
# Clone the repository
git clone https://github.com/abdullahiibrahim64485-dot/Deployment-Panic-Intensity-Monitor.git

# Navigate to project directory
cd Deployment-Panic-Intensity-Monitor

# Install dependencies
npm install

# Run contract checks
clarinet check
```

### Testing

```bash
# Run all tests
npm test

# Run specific contract tests
clarinet test tests/friday-evening-deploy-risk-calculator_test.ts
clarinet test tests/rollback-speedrun-leaderboard_test.ts
```

### Deployment

```bash
# Check contracts before deployment
clarinet check

# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## Contract Interactions

### Recording a Deployment

```clarity
;; Calculate risk before deploying
(contract-call? .friday-evening-deploy-risk-calculator 
  calculate-deployment-risk 
  u5    ;; confidence level (1-10)
  u18   ;; hour of day (0-23)
  u5)   ;; day of week (1-7, where 5=Friday)
```

### Recording a Rollback

```clarity
;; Start rollback timer when issue detected
(contract-call? .rollback-speedrun-leaderboard 
  start-rollback-timer 
  u12345)  ;; deployment-id

;; Complete rollback and record time
(contract-call? .rollback-speedrun-leaderboard 
  complete-rollback 
  u12345)  ;; deployment-id
```

## Security Considerations

- All contract functions include proper authorization checks
- Input validation on all public functions
- Immutable deployment records prevent tampering
- Principal-based access control for sensitive operations

## Future Enhancements

- Integration with CI/CD pipelines
- Slack/Discord notifications for high-risk deployments
- Machine learning predictions for risk scoring
- Multi-team competition features
- NFT badges for rollback achievements
- Integration with monitoring tools (DataDog, New Relic)

## Contributing

Contributions are welcome! Please see our contributing guidelines and code of conduct.

### Development Workflow

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests: `clarinet test`
5. Submit a pull request

## License

MIT License - see LICENSE file for details

## Support

For issues, questions, or contributions:
- Open an issue on GitHub
- Contact: abdullahiibrahim64485@gmail.com

## Acknowledgments

Built with Clarity and Clarinet for the Stacks blockchain ecosystem.

---

**Disclaimer**: This system is designed for tracking and gamification purposes. Always follow your organization's deployment policies and best practices.
