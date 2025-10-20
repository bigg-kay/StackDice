# StackDice

A provably fair dice rolling casino game built on the Stacks blockchain with customizable multipliers and on-chain randomness verification.

## Overview

StackDice is a decentralized gambling application that allows users to place bets on dice rolls with outcomes ranging from 1 to 100. The contract implements provably fair randomness using Stacks blockchain's VRF (Verifiable Random Function) to ensure transparency and trustworthiness. Players can choose to bet on either rolling over or under a specific number, with automatic payout calculations based on the winning probability.

## Features

- **Provably Fair Randomness**: Uses Stacks blockchain VRF seeds combined with game-specific entropy for verifiable random number generation
- **Flexible Betting Options**: Players can bet on "roll over" or "roll under" with any prediction value between 1-100
- **Dynamic Multipliers**: Automatically calculated payouts based on win probability with a 2% house edge
- **On-Chain Verification**: Anyone can verify the fairness of any resolved game using the `verify-game-fairness` function
- **Player Statistics**: Comprehensive tracking of games played, total wagered, wins, and losses per player
- **Contract Statistics**: Global tracking of all games, total wagered amounts, and payouts
- **House Fund Management**: Contract owner can fund and withdraw from the house balance
- **Pause Mechanism**: Emergency pause functionality for contract security
- **Bet Limits**: Configurable minimum (1 STX) and maximum (100 STX) bet amounts

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Version**: 1.0.0

### Contract Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| MIN-BET-AMOUNT | 1,000,000 microSTX | Minimum bet (1 STX) |
| MAX-BET-AMOUNT | 100,000,000 microSTX | Maximum bet (100 STX) |
| MIN-DICE-VALUE | 1 | Minimum dice roll value |
| MAX-DICE-VALUE | 100 | Maximum dice roll value |
| HOUSE-EDGE | 2% | House edge percentage |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks authorization |
| u101 | ERR-INSUFFICIENT-BALANCE | Insufficient balance for operation |
| u102 | ERR-INVALID-BET-AMOUNT | Bet amount outside allowed range |
| u103 | ERR-INVALID-MULTIPLIER | Invalid multiplier value |
| u104 | ERR-INVALID-PREDICTION | Invalid prediction value |
| u105 | ERR-GAME-NOT-FOUND | Game ID does not exist |
| u106 | ERR-GAME-ALREADY-RESOLVED | Game already resolved |
| u107 | ERR-CONTRACT-PAUSED | Contract is paused |
| u108 | ERR-WITHDRAWAL-FAILED | Withdrawal operation failed |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd StackDice
```

2. Install dependencies:
```bash
cd StackDice_contract
npm install
```

3. Run tests:
```bash
npm test
```

4. Run tests with coverage:
```bash
npm run test:report
```

5. Run tests in watch mode:
```bash
npm run test:watch
```

## Usage Examples

### Playing the Game

#### Step 1: Place a Bet

```clarity
;; Bet 5 STX on rolling over 50
(contract-call? .StackDice play-dice u5000000 u50 true)

;; Bet 10 STX on rolling under 75
(contract-call? .StackDice play-dice u10000000 u75 false)
```

The `play-dice` function returns a game ID that you'll need for resolution.

**Parameters:**
- `bet-amount`: Amount to bet in microSTX (1 STX = 1,000,000 microSTX)
- `prediction`: Number between 1-100 to bet on
- `is-roll-over`: `true` for "roll over", `false` for "roll under"

#### Step 2: Resolve the Game

Games must be resolved in a subsequent block to ensure randomness. Anyone can call the resolve function:

```clarity
;; Resolve game with ID 0
(contract-call? .StackDice resolve-game u0)
```

This returns the dice result, whether the player won, and the payout amount.

### Checking Game Results

```clarity
;; Get game details
(contract-call? .StackDice get-game u0)

;; Verify game fairness
(contract-call? .StackDice verify-game-fairness u0)
```

### Viewing Statistics

```clarity
;; Get player statistics
(contract-call? .StackDice get-player-stats 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get overall contract statistics
(contract-call? .StackDice get-contract-stats)

;; Get house balance
(contract-call? .StackDice get-house-balance)
```

### Calculating Odds

```clarity
;; Get multiplier for rolling over 50
(contract-call? .StackDice get-multiplier u50 true)

;; Get win chance percentage for rolling under 75
(contract-call? .StackDice get-win-chance u75 false)
```

## Contract Functions Documentation

### Public Functions

#### `fund-house`
Deposits STX into the house balance to cover potential payouts.

**Access**: Contract owner only
**Parameters**: `amount` (uint) - Amount in microSTX
**Returns**: `(response bool uint)`

```clarity
(define-public (fund-house (amount uint)))
```

#### `play-dice`
Places a bet on a dice roll.

**Access**: Any user
**Parameters**:
- `bet-amount` (uint) - Bet amount in microSTX
- `prediction` (uint) - Target number (1-100)
- `is-roll-over` (bool) - Roll over (true) or under (false)

**Returns**: `(response uint uint)` - Game ID on success

```clarity
(define-public (play-dice (bet-amount uint) (prediction uint) (is-roll-over bool)))
```

#### `resolve-game`
Resolves a pending game and distributes payouts.

**Access**: Any user (must be called in a block after the bet)
**Parameters**: `game-id` (uint) - ID of the game to resolve
**Returns**: `(response {dice-result: uint, won: bool, payout: uint} uint)`

```clarity
(define-public (resolve-game (game-id uint)))
```

#### `withdraw-house-funds`
Withdraws funds from the house balance.

**Access**: Contract owner only
**Parameters**: `amount` (uint) - Amount to withdraw in microSTX
**Returns**: `(response bool uint)`

```clarity
(define-public (withdraw-house-funds (amount uint)))
```

#### `set-contract-paused`
Pauses or unpauses the contract.

**Access**: Contract owner only
**Parameters**: `paused` (bool) - Pause state
**Returns**: `(response bool uint)`

```clarity
(define-public (set-contract-paused (paused bool)))
```

### Read-Only Functions

#### `get-game`
Retrieves complete game information.

**Parameters**: `game-id` (uint)
**Returns**: `(optional game-record)`

```clarity
(define-read-only (get-game (game-id uint)))
```

#### `get-player-stats`
Retrieves player statistics.

**Parameters**: `player` (principal)
**Returns**: `(optional {games-played: uint, total-wagered: uint, total-won: uint, total-lost: uint})`

```clarity
(define-read-only (get-player-stats (player principal)))
```

#### `get-house-balance`
Returns the current house balance.

**Returns**: `(response uint uint)`

```clarity
(define-read-only (get-house-balance))
```

#### `get-contract-stats`
Returns overall contract statistics.

**Returns**: `(response {total-games-played: uint, total-wagered: uint, total-payouts: uint, house-balance: uint, contract-paused: bool} uint)`

```clarity
(define-read-only (get-contract-stats))
```

#### `get-multiplier`
Calculates the payout multiplier for a given prediction.

**Parameters**:
- `prediction` (uint)
- `is-roll-over` (bool)

**Returns**: `(response uint uint)` - Multiplier scaled by 100 (e.g., 200 = 2x)

```clarity
(define-read-only (get-multiplier (prediction uint) (is-roll-over bool)))
```

#### `get-win-chance`
Calculates the win chance percentage.

**Parameters**:
- `prediction` (uint)
- `is-roll-over` (bool)

**Returns**: `(response uint uint)` - Win chance as a percentage

```clarity
(define-read-only (get-win-chance (prediction uint) (is-roll-over bool)))
```

#### `get-game-nonce`
Returns the next game ID.

**Returns**: `(response uint uint)`

```clarity
(define-read-only (get-game-nonce))
```

#### `verify-game-fairness`
Verifies that a resolved game's dice roll was fair by recalculating it.

**Parameters**: `game-id` (uint)
**Returns**: `(response {game-id: uint, recorded-result: (optional uint), recalculated-result: uint, matches: bool} uint)`

```clarity
(define-read-only (verify-game-fairness (game-id uint)))
```

## Game Mechanics

### How the Dice Roll Works

1. **Place Bet**: Player calls `play-dice` with bet amount, prediction, and roll type
2. **Game Created**: Contract creates a game record and transfers the bet amount
3. **Wait for Next Block**: At least one block must pass to ensure randomness
4. **Resolution**: Anyone calls `resolve-game` to generate the dice roll and determine outcome
5. **Payout**: If the player wins, payout is automatically transferred

### Randomness Generation

The contract uses a multi-layered approach to generate randomness:

1. **VRF Seed**: Uses the block's VRF seed from the Stacks blockchain
2. **Game-Specific Entropy**: Combines VRF seed with game ID and player address
3. **SHA256 Hashing**: Creates a combined hash for additional entropy
4. **Modulo Operation**: Converts the hash to a number between 1-100

### Multiplier Calculation

The payout multiplier is calculated based on win probability:

```
multiplier = (100 - house_edge) / win_chance
```

For example:
- **Roll over 50**: Win chance = 49%, Multiplier = 2.00x
- **Roll over 90**: Win chance = 9%, Multiplier = 10.89x
- **Roll under 25**: Win chance = 24%, Multiplier = 4.08x

### Payout Calculation

```
payout = bet_amount * multiplier
```

The house edge is 2%, meaning the expected return to players is 98% over time.

## Deployment Guide

### Using Clarinet

1. **Configure deployment settings** in `Clarinet.toml`:

```toml
[contracts.StackDice]
path = "contracts/StackDice.clar"
```

2. **Check the contract**:
```bash
clarinet check
```

3. **Deploy to testnet**:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

4. **Deploy to mainnet**:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

### Post-Deployment Steps

1. **Fund the house**:
```clarity
(contract-call? .StackDice fund-house u100000000000) ;; Fund with 100,000 STX
```

2. **Verify deployment**:
```clarity
(contract-call? .StackDice get-contract-stats)
```

3. **Test with a small bet**:
```clarity
(contract-call? .StackDice play-dice u1000000 u50 true)
```

## Security Considerations

### Auditing

- This contract has not been formally audited. Use at your own risk.
- Thoroughly test on testnet before mainnet deployment.
- Consider engaging a professional security auditor before handling significant funds.

### Known Considerations

1. **Block Delay Requirement**: Games must be resolved in a subsequent block to prevent same-block manipulation
2. **House Balance**: The contract owner must ensure sufficient house balance to cover potential payouts
3. **Randomness Source**: Relies on Stacks blockchain VRF, which is designed to be unpredictable and verifiable
4. **Reentrancy Protection**: Clarity's design prevents reentrancy attacks
5. **Integer Overflow**: Clarity prevents integer overflow by default

### Best Practices

1. **Start Small**: Begin with modest house funding and bet limits
2. **Monitor House Balance**: Regularly check that the house can cover maximum potential payouts
3. **Emergency Pause**: Use the pause function if suspicious activity is detected
4. **Regular Audits**: Review game statistics and player activity patterns
5. **Gradual Scaling**: Increase bet limits gradually as confidence in the system grows

### Owner Responsibilities

- Maintain adequate house balance for payouts
- Monitor contract for unusual activity
- Keep private keys secure
- Use the pause mechanism responsibly
- Withdraw excess funds periodically to reduce risk exposure

## Development and Testing

### Running Tests

```bash
cd StackDice_contract
npm test
```

### Test Coverage

```bash
npm run test:report
```

### Continuous Testing

```bash
npm run test:watch
```

### Writing Tests

Tests are written using Vitest and the Clarinet SDK. Example test structure:

```typescript
import { describe, expect, it } from "vitest";

describe("StackDice Contract", () => {
  it("should allow placing a bet", () => {
    // Test implementation
  });

  it("should resolve game correctly", () => {
    // Test implementation
  });
});
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with a clear description

## License

ISC

## Support

For issues, questions, or contributions, please open an issue on the repository.

## Disclaimer

This software is provided "as is" without warranty of any kind. Gambling involves risk. Only bet what you can afford to lose. This contract is for educational and entertainment purposes. Users are responsible for compliance with local gambling laws and regulations.
