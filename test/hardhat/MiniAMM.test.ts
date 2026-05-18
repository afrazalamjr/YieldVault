import { expect } from "chai";
import { ethers } from "hardhat";

describe("MiniAMM", () => {
  it("swaps with constant product formula", async () => {
    const [admin, user] = await ethers.getSigners();
    const MiniToken = await ethers.getContractFactory("MiniToken");
    const tokenA = await MiniToken.deploy("A", "A", admin.address);
    const tokenB = await MiniToken.deploy("B", "B", admin.address);
    await tokenA.waitForDeployment();
    await tokenB.waitForDeployment();

    const addrA = await tokenA.getAddress();
    const addrB = await tokenB.getAddress();

    await tokenA.mint(admin.address, ethers.parseEther("10000"));
    await tokenB.mint(admin.address, ethers.parseEther("10000"));

    const MiniAMM = await ethers.getContractFactory("MiniAMM");
    const amm = await MiniAMM.deploy(addrA, addrB);
    await amm.waitForDeployment();
    const ammAddr = await amm.getAddress();

    await tokenA.approve(ammAddr, ethers.MaxUint256);
    await tokenB.approve(ammAddr, ethers.MaxUint256);
    await amm.addLiquidity(ethers.parseEther("1000"), ethers.parseEther("1000"));

    await tokenA.mint(user.address, ethers.parseEther("100"));
    await tokenA.connect(user).approve(ammAddr, ethers.MaxUint256);

    const before = await tokenB.balanceOf(user.address);
    await amm.connect(user).swap(addrA, addrB, ethers.parseEther("10"), 0n);
    const after = await tokenB.balanceOf(user.address);
    expect(after).to.be.gt(before);
  });
});
