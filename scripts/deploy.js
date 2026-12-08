const { ethers } = require("hardhat");

async function main() {
  console.log("Deploying NFTMarketplace...");

  const Factory = await ethers.getContractFactory("NFTMarketplace");
  const contract = await Factory.deploy();
  await contract.deployed();

  console.log("NFTMarketplace deployed to:", contract.address);
}

main().then(() => process.exit(0)).catch((error) => { console.error(error); process.exit(1); });
