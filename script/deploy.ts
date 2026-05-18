import { ethers, upgrades } from "hardhat";

async function main() {
  const [deployer] = await ethers.getSigners();
  console.log("Deploying with:", deployer.address);

  const MiniToken = await ethers.getContractFactory("MiniToken");
  const stakingToken = await MiniToken.deploy("Stake Token", "STK", deployer.address);
  await stakingToken.waitForDeployment();

  const rewardToken = await MiniToken.deploy("Reward Token", "RWD", deployer.address);
  await rewardToken.waitForDeployment();

  const stakingAddr = await stakingToken.getAddress();
  const rewardAddr = await rewardToken.getAddress();

  await (await stakingToken.mint(deployer.address, ethers.parseEther("1000000"))).wait();
  await (await rewardToken.mint(deployer.address, ethers.parseEther("1000000"))).wait();

  const VaultV1 = await ethers.getContractFactory("VaultV1");
  const vault = await upgrades.deployProxy(
    VaultV1,
    [deployer.address, stakingAddr, rewardAddr, ethers.ZeroAddress, 500n],
    { kind: "uups", initializer: "initialize" }
  );
  await vault.waitForDeployment();
  const vaultAddr = await vault.getAddress();

  const TimeLock = await ethers.getContractFactory("TimeLock");
  const timeLock = await TimeLock.deploy(stakingAddr, vaultAddr, 500n, deployer.address);
  await timeLock.waitForDeployment();

  const RewardManager = await ethers.getContractFactory("RewardManager");
  const rewardManager = await RewardManager.deploy(rewardAddr, deployer.address, 500n);
  await rewardManager.waitForDeployment();

  const MiniAMM = await ethers.getContractFactory("MiniAMM");
  const amm = await MiniAMM.deploy(stakingAddr, rewardAddr);
  await amm.waitForDeployment();

  const FlashLoan = await ethers.getContractFactory("FlashLoan");
  const flashLoan = await FlashLoan.deploy(stakingAddr, deployer.address);
  await flashLoan.waitForDeployment();

  await (await rewardToken.approve(vaultAddr, ethers.parseEther("100000"))).wait();

  console.log("\n=== YieldVault Deployment ===");
  console.log("StakingToken:", stakingAddr);
  console.log("RewardToken:", rewardAddr);
  console.log("Vault (proxy):", vaultAddr);
  console.log("TimeLock:", await timeLock.getAddress());
  console.log("RewardManager:", await rewardManager.getAddress());
  console.log("MiniAMM:", await amm.getAddress());
  console.log("FlashLoan:", await flashLoan.getAddress());
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
