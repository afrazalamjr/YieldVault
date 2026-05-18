import { expect } from "chai";
import { ethers, upgrades } from "hardhat";
import { time } from "@nomicfoundation/hardhat-network-helpers";

describe("VaultV1", () => {
  async function deployFixture() {
    const [admin, user] = await ethers.getSigners();

    const MiniToken = await ethers.getContractFactory("MiniToken");
    const staking = await MiniToken.deploy("STK", "STK", admin.address);
    const reward = await MiniToken.deploy("RWD", "RWD", admin.address);
    await staking.waitForDeployment();
    await reward.waitForDeployment();

    const stakingAddr = await staking.getAddress();
    const rewardAddr = await reward.getAddress();

    await staking.mint(user.address, ethers.parseEther("10000"));
    await reward.mint(admin.address, ethers.parseEther("100000"));

    const VaultV1 = await ethers.getContractFactory("VaultV1");
    const vault = await upgrades.deployProxy(
      VaultV1,
      [admin.address, stakingAddr, rewardAddr, ethers.ZeroAddress, 1000n],
      { kind: "uups" }
    );
    await vault.waitForDeployment();
    const vaultAddr = await vault.getAddress();

    await reward.approve(vaultAddr, ethers.MaxUint256);
    await staking.connect(user).approve(vaultAddr, ethers.MaxUint256);

    return { admin, user, staking, reward, vault, vaultAddr };
  }

  it("deposits and accrues rewards", async () => {
    const { user, staking, vault } = await deployFixture();
    const amount = ethers.parseEther("1000");

    await vault.connect(user).deposit(amount);
    expect(await vault.balanceOf(user.address)).to.eq(amount);

    await time.increase(365 * 24 * 60 * 60);
    const pending = await vault.pendingRewards(user.address);
    expect(pending).to.be.gt(0);
  });

  it("claims rewards", async () => {
    const { user, reward, vault } = await deployFixture();
    await vault.connect(user).deposit(ethers.parseEther("1000"));
    await time.increase(30 * 24 * 60 * 60);

    const before = await reward.balanceOf(user.address);
    await vault.connect(user).claimRewards();
    const after = await reward.balanceOf(user.address);
    expect(after).to.be.gt(before);
  });

  it("upgrades to VaultV2", async () => {
    const { user, vault, vaultAddr } = await deployFixture();
    await vault.connect(user).deposit(ethers.parseEther("500"));

    const VaultV2 = await ethers.getContractFactory("VaultV2");
    const upgraded = await upgrades.upgradeProxy(vaultAddr, VaultV2);
    await upgraded.initializeV2(15_000n, 1);

    expect(await upgraded.bonusMultiplierBps()).to.eq(15_000n);
  });
});
