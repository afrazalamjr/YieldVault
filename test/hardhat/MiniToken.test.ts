import { expect } from "chai";
import { ethers } from "hardhat";
import { MiniToken } from "../../typechain-types";
import { SignerWithAddress } from "@nomicfoundation/hardhat-ethers/signers";

describe("MiniToken", () => {
  let token: MiniToken;
  let admin: SignerWithAddress;
  let user: SignerWithAddress;

  beforeEach(async () => {
    [admin, user] = await ethers.getSigners();
    const Factory = await ethers.getContractFactory("MiniToken");
    token = await Factory.deploy("Mini", "MINI", admin.address);
    await token.waitForDeployment();
  });

  it("mints with MINTER_ROLE", async () => {
    await token.mint(user.address, ethers.parseEther("100"));
    expect(await token.balanceOf(user.address)).to.eq(ethers.parseEther("100"));
  });

  it("supports EIP-2612 permit", async () => {
    const amount = ethers.parseEther("50");
    const deadline = ethers.MaxUint256;
    const nonce = await token.nonces(user.address);
    const { chainId } = await ethers.provider.getNetwork();
    const domain = {
      name: "Mini",
      version: "1",
      chainId,
      verifyingContract: await token.getAddress(),
    };
    const types = {
      Permit: [
        { name: "owner", type: "address" },
        { name: "spender", type: "address" },
        { name: "value", type: "uint256" },
        { name: "nonce", type: "uint256" },
        { name: "deadline", type: "uint256" },
      ],
    };
    const value = {
      owner: user.address,
      spender: admin.address,
      value: amount,
      nonce,
      deadline,
    };
    const sig = await user.signTypedData(domain, types, value);
    const { v, r, s } = ethers.Signature.from(sig);
    await token.permit(user.address, admin.address, amount, deadline, v, r, s);
    expect(await token.allowance(user.address, admin.address)).to.eq(amount);
  });
});
