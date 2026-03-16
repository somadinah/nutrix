## Overview

NutriX is a decentralized blockchain-based nutrient tracking system that incentivizes healthy eating habits by rewarding users for recording their daily food intake. Built on the Stacks blockchain using Clarity smart contracts, NutriX allows users to log their meals, track nutritional data, and earn rewards for consistent healthy behavior.

## Features

- **Daily Food Logging**: Record meals with detailed nutritional information (calories, protein, carbs, fats, vitamins)
- **Reward System**: Earn tokens for consistent daily logging and meeting nutritional goals
- **Nutritional Goals**: Set and track personalized daily nutritional targets
- **Streak Tracking**: Maintain logging streaks for bonus rewards
- **Leaderboard**: Community-driven ranking system for most active users
- **Admin Controls**: Contract owner can manage reward rates and system parameters

## Contract Functions

### User Registration
- `register-user`: Register a new user with personalized nutritional goals

### Food Logging
- `log-food-entry`: Record a food entry with complete nutritional data
- `get-user-entries`: Retrieve all food entries for a specific user and date

### Rewards
- `claim-daily-reward`: Claim rewards for meeting daily logging requirements
- `get-user-rewards`: Check total rewards earned by a user

### Statistics
- `get-daily-nutrition`: Get total nutrition for a user on a specific date
- `get-user-streak`: Check current logging streak
- `get-leaderboard-entry`: View user's leaderboard position

### Admin Functions
- `update-reward-rate`: Modify the daily reward amount
- `update-goal-multiplier`: Adjust bonus multiplier for meeting goals

## Technical Details

- **Language**: Clarity (Stacks Blockchain)
- **Development Tool**: Clarinet
- **Token Standard**: Fungible tokens for rewards
- **No External Dependencies**: Self-contained contract with no cross-contract calls

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Installation

```bash
cd nutrix
npm install
```

### Testing

```bash
clarinet check
clarinet test
```

## Project Structure

```
nutrix/
├── contracts/
│   └── nutrix.clar
├── tests/
├── settings/
├── docs/
├── Clarinet.toml
├── package.json
└── README.md
```

## Nutritional Tracking

Users can log the following nutritional data:
- Calories (kcal)
- Protein (grams)
- Carbohydrates (grams)
- Fats (grams)
- Fiber (grams)
- Vitamins (mg)

## Reward Mechanism

1. **Daily Logging Reward**: Earn tokens for each food entry logged
2. **Goal Achievement Bonus**: Extra rewards for meeting daily nutritional goals
3. **Streak Multiplier**: Consecutive days of logging multiply reward amounts
4. **Consistency Incentive**: Long-term tracking encourages healthy habits

## Security Features

- Owner-only admin functions
- Input validation for all nutritional data
- Overflow protection on calculations
- Immutable food entry records

## Future Enhancements

- Integration with fitness trackers
- Community challenges and competitions
- Nutritional analysis and recommendations
- Export functionality for health reports

## License

MIT License

## Contact

For questions and support, please open an issue in the repository.
