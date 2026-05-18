# YieldVault Architecture

## Overview

YieldVault is an upgradeable DeFi yield protocol demonstrating core EVM + DeFi patterns in a 2–4 week learning scope.

```text
┌─────────────┐     deposit      ┌──────────────┐
│   User      │ ───────────────► │  VaultV1/V2  │
│  (wallet)   │ ◄─────────────── │  (UUPS proxy)│
└─────────────┘   withdraw/claim └──────┬───────┘
                                        │
                    ┌───────────────────┼───────────────────┐
                    ▼                   ▼                   ▼
              ┌──────────┐        ┌──────────┐       ┌──────────┐
              │ MiniToken│        │ TimeLock │       │ MiniAMM  │
              │ (STK/RWD)│        │          │       │ x*y=k    │
              └──────────┘        └──────────┘       └──────────┘
```

## Contract Layers

| Layer | Contracts | Purpose |
|-------|-----------|---------|
| Tokens | `MiniToken` | ERC20 + EIP-2612 permit + role-based mint/burn |
| Core | `VaultV1`, `VaultV2` | Staking, rewards, pause, UUPS upgrade |
| Modules | `TimeLock`, `RewardManager` | Lock periods, APR config |
| Phase 3 | `MiniAMM`, `FlashLoan` | AMM swaps, flash loans |
| Libs | `Errors`, `RewardMath` | Gas-optimized shared logic |

## Reward Formula

```text
reward = stakeAmount × timeStaked × aprBps / (365 days × 10_000)
```

VaultV2 applies a loyalty multiplier when `timeStaked >= loyaltyThreshold`.

## Upgrade Path (UUPS)

```text
VaultV1 (implementation)
    │
    ▼
ERC1967Proxy  ◄── user-facing address (never changes)
    │
    ▼ upgradeTo() via UPGRADER_ROLE
VaultV2 (new implementation + initializeV2)
```

Storage gaps (`__gap`, `__gapV2`) prevent layout collisions.

## Access Control

| Role | Capability |
|------|------------|
| `DEFAULT_ADMIN_ROLE` | Grant/revoke roles |
| `PAUSER_ROLE` | pause / unpause vault |
| `UPGRADER_ROLE` | UUPS upgrades |
| `REWARD_MANAGER_ROLE` | Set APR |
| `MINTER_ROLE` / `BURNER_ROLE` | Token supply |

## Gas Optimizations

- Custom errors (`Errors.sol`)
- Immutable variables (`TimeLock`, `FlashLoan`, `MiniAMM` tokens)
- Packed structs (`TimeLock.Lock`: uint128 + uint64 + uint64)
- `unchecked` in `RewardMath` and fee math

## Testing Strategy

| Suite | Location | Focus |
|-------|----------|-------|
| Hardhat | `test/hardhat/` | Integration, upgrades, permit |
| Foundry | `test/foundry/` | Fuzzing, unit tests |
| Fork | `test/foundry/Fork.t.sol` | Mainnet state reads |

## Deployment Flow

1. `npm install` + `forge install foundry-rs/forge-std`
2. `npx hardhat compile`
3. `npx hardhat run script/deploy.ts --network localhost`
4. Copy addresses to `frontend/.env`
5. `cd frontend && npm install && npm run dev`

## Phase Roadmap

- **Phase 1** — ERC20, Vault, TimeLock ✅
- **Phase 2** — UUPS V1 → V2 ✅
- **Phase 3** — MiniAMM, FlashLoan ✅
- **Stretch** — ERC721 rewards, Chainlink oracles (add `contracts/oracle/`)
