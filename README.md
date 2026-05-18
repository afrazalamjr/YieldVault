# YieldVault

Upgradeable DeFi yield protocol — a 2–4 week starter project covering core EVM and DeFi concepts.

## Features

- **ERC-20** — Custom reward token with mint/burn, roles, EIP-2612 permit
- **Staking vault** — Deposit, withdraw, time-based rewards, claim
- **Time lock** — Lock period, early-exit penalty, extend lock
- **UUPS upgrades** — VaultV1 → VaultV2 with loyalty bonus
- **Access control** — Admin, reward manager, pauser, upgrader
- **Gas optimization** — Custom errors, immutables, packed structs
- **Mini AMM** — Constant-product swaps and liquidity
- **Flash loans** — Borrow / execute / repay in one transaction
- **Testing** — Hardhat + Foundry + fuzz + fork template
- **Frontend** — React + Vite + ethers v6

## Project Structure

```text
YieldVault/
├── contracts/
│   ├── MiniToken.sol
│   ├── VaultV1.sol
│   ├── VaultV2.sol
│   ├── TimeLock.sol
│   ├── RewardManager.sol
│   ├── MiniAMM.sol
│   ├── FlashLoan.sol
│   ├── interfaces/
│   └── libraries/
├── test/
│   ├── hardhat/
│   └── foundry/
├── script/
│   ├── deploy.ts
│   └── upgrade.ts
├── frontend/
├── docs/
│   ├── ARCHITECTURE.md
│   └── PHASES.md
├── hardhat.config.ts
└── foundry.toml
```

## Quick Start

### Prerequisites

- Node.js 18+
- [Foundry](https://book.getfoundry.sh/getting-started/installation) (optional, for `forge test`)

### Install

```bash
npm install
forge install foundry-rs/forge-std --no-commit
```

### Compile & Test

```bash
npx hardhat compile
npm test
forge test
```

### Local Deploy

```bash
# Terminal 1
npx hardhat node

# Terminal 2
npm run deploy:local
```

Copy printed addresses into `frontend/.env`:

```env
VITE_VAULT_ADDRESS=0x...
VITE_STAKING_TOKEN_ADDRESS=0x...
VITE_REWARD_TOKEN_ADDRESS=0x...
VITE_CHAIN_ID=31337
```

### Frontend

```bash
cd frontend && npm install && npm run dev
```

### Upgrade to V2

```bash
VAULT_PROXY_ADDRESS=0x... npx hardhat run script/upgrade.ts --network localhost
```

## Documentation

- [Architecture](docs/ARCHITECTURE.md)
- [Learning phases](docs/PHASES.md)

## License

MIT
