import { ethers, upgrades } from "hardhat";

async function main() {
  const proxyAddress = process.env.VAULT_PROXY_ADDRESS;
  if (!proxyAddress) throw new Error("Set VAULT_PROXY_ADDRESS in .env");

  const VaultV2 = await ethers.getContractFactory("VaultV2");
  const upgraded = await upgrades.upgradeProxy(proxyAddress, VaultV2);
  await upgraded.waitForDeployment();

  const vault = await ethers.getContractAt("VaultV2", proxyAddress);
  await (await vault.initializeV2(12_000n, 30 * 24 * 60 * 60)).wait();

  console.log("Vault upgraded to V2 at:", proxyAddress);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
