// Update after deployment (script/deploy.ts output)
export const CONTRACTS = {
  vault: import.meta.env.VITE_VAULT_ADDRESS || "",
  stakingToken: import.meta.env.VITE_STAKING_TOKEN_ADDRESS || "",
  rewardToken: import.meta.env.VITE_REWARD_TOKEN_ADDRESS || "",
  chainId: Number(import.meta.env.VITE_CHAIN_ID || 31337),
};

export const VAULT_ABI = [
  "function deposit(uint256 amount)",
  "function withdraw(uint256 amount)",
  "function claimRewards()",
  "function pendingRewards(address user) view returns (uint256)",
  "function balanceOf(address user) view returns (uint256)",
  "function totalStaked() view returns (uint256)",
  "function aprBps() view returns (uint256)",
];

export const ERC20_ABI = [
  "function approve(address spender, uint256 amount) returns (bool)",
  "function allowance(address owner, address spender) view returns (uint256)",
  "function balanceOf(address account) view returns (uint256)",
  "function decimals() view returns (uint8)",
  "function symbol() view returns (string)",
];
