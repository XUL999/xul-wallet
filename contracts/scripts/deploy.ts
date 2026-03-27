/**
 * XUL Wallet - 智能合约部署脚本
 * 完整 Phase 2-6 合约部署
 * 
 * 使用方法:
 * 1. 安装依赖: npm install
 * 2. 配置 .env 文件
 * 3. 运行: npx hardhat run scripts/deploy.ts --network xul
 */

import { ethers } from "ethers";
import * as fs from "fs";

// ============== 网络配置 ==============
const XUL_NETWORK = {
  name: "xul-mainnet",
  chainId: 9999,
  rpcUrl: "https://rpc.rswl.ai",
  explorer: "https://scan.rswl.ai/api",
};

// ============== 部署者配置 ==============
const DEPLOYER_PRIVATE_KEY = process.env.DEPLOYER_PRIVATE_KEY || "";
const DEPLOYER_ADDRESS = process.env.DEPLOYER_ADDRESS || "";

// ============== 合约地址记录 ==============
interface DeployedContracts {
  [key: string]: {
    address: string;
    deployTx: string;
    deployBlock: number;
  };
}

const deployedContracts: DeployedContracts = {};

// ============== 部署函数 ==============

async function deployContract(
  name: string,
  artifactPath: string,
  args: any[],
  deployer: ethers.Wallet
): Promise<string> {
  console.log(`\n📦 部署 ${name}...`);
  
  const artifact = require(artifactPath);
  const factory = new ethers.ContractFactory(
    artifact.abi,
    artifact.bytecode,
    deployer
  );
  
  const contract = await factory.deploy(...args);
  await contract.waitForDeployment();
  
  const address = await contract.getAddress();
  const tx = contract.deploymentTransaction();
  
  console.log(`✅ ${name} 部署成功!`);
  console.log(`   地址: ${address}`);
  console.log(`   交易: ${tx?.hash}`);
  
  deployedContracts[name] = {
    address,
    deployTx: tx?.hash || "",
    deployBlock: (await ethers.provider.getBlock("latest"))?.number || 0,
  };
  
  return address;
}

// ============== 主部署流程 ==============

async function main() {
  console.log("🚀 XUL 合约部署开始...");
  console.log(`📡 网络: ${XUL_NETWORK.name}`);
  console.log(`🔗 RPC: ${XUL_NETWORK.rpcUrl}`);
  
  // 连接钱包
  const provider = new ethers.JsonRpcProvider(XUL_NETWORK.rpcUrl);
  const deployer = new ethers.Wallet(DEPLOYER_PRIVATE_KEY, provider);
  
  console.log(`👛 部署者: ${deployer.address}`);
  
  // 检查余额
  const balance = await provider.getBalance(deployer.address);
  console.log(`💰 余额: ${ethers.formatEther(balance)} XUL`);
  
  // ========== Phase 2: Staking & Governance ==========
  
  // 1. 部署 StakingVault
  const stakingVaultAddress = await deployContract(
    "StakingVault",
    "../artifacts/contracts/solidity/StakingVault.sol/StakingVault.json",
    [DEPLOYER_ADDRESS, 14 * 24 * 60 * 60],
    deployer
  );
  
  // 2. 部署 Governance
  const governanceAddress = await deployContract(
    "Governance",
    "../artifacts/contracts/solidity/Governance.sol/Governance.json",
    [DEPLOYER_ADDRESS, stakingVaultAddress, 10_000_000n * 10n ** 18n],
    deployer
  );
  
  // 3. 设置 StakingVault 的治理合约
  const stakingVault = new ethers.Contract(
    stakingVaultAddress,
    require("../artifacts/contracts/solidity/StakingVault.sol/StakingVault.json").abi,
    deployer
  );
  await (await stakingVault.setGovernance(governanceAddress)).wait();
  console.log("✅ StakingVault.setGovernance() 完成");
  
  // ========== Phase 3: Treasury & POWEREngine ==========
  
  // 4. 部署 Treasury
  const treasuryAddress = await deployContract(
    "Treasury",
    "../artifacts/contracts/solidity/Treasury.sol/Treasury.json",
    [DEPLOYER_ADDRESS],
    deployer
  );
  
  // 5. 部署 POWEREngine
  const powerEngineAddress = await deployContract(
    "POWEREngine",
    "../artifacts/contracts/solidity/POWEREngine.sol/POWEREngine.json",
    [],
    deployer
  );
  
  // ========== Phase 4: Ecosystem ==========
  
  // 6. 部署 DataRegistry
  const dataRegistryAddress = await deployContract(
    "DataRegistry",
    "../artifacts/contracts/solidity/DataRegistry.sol/DataRegistry.json",
    [DEPLOYER_ADDRESS],
    deployer
  );
  
  // 7. 部署 ModelRegistry
  const modelRegistryAddress = await deployContract(
    "ModelRegistry",
    "../artifacts/contracts/solidity/ModelRegistry.sol/ModelRegistry.json",
    [DEPLOYER_ADDRESS],
    deployer
  );
  
  // ========== Phase 5: AI Contracts ==========
  
  // 8. 部署 ZKMLProcessor
  const zkmlProcessorAddress = await deployContract(
    "ZKMLProcessor",
    "../artifacts/contracts/solidity/ZKMLProcessor.sol/ZKMLProcessor.json",
    [DEPLOYER_ADDRESS],
    deployer
  );
  
  // 9. 部署 AIOracle
  const aiOracleAddress = await deployContract(
    "AIOracle",
    "../artifacts/contracts/solidity/AIOracle.sol/AIOracle.json",
    [DEPLOYER_ADDRESS],
    deployer
  );
  
  // 10. 部署 ComputeMarket
  const computeMarketAddress = await deployContract(
    "ComputeMarket",
    "../artifacts/contracts/solidity/ComputeMarket.sol/ComputeMarket.json",
    [DEPLOYER_ADDRESS, DEPLOYER_ADDRESS],
    deployer
  );
  
  // ========== Phase 5: 初始化合约关联 ==========
  
  console.log("\n🔗 初始化合约关联...");
  
  // 设置 ZKML 的治理合约
  const zkml = new ethers.Contract(
    zkmlProcessorAddress,
    require("../artifacts/contracts/solidity/ZKMLProcessor.sol/ZKMLProcessor.json").abi,
    deployer
  );
  await (await zkml.setGovernance(governanceAddress)).wait();
  console.log("✅ ZKMLProcessor.setGovernance() 完成");
  
  // 设置 AIOracle 的 ZKML 处理器
  const aiOracle = new ethers.Contract(
    aiOracleAddress,
    require("../artifacts/contracts/solidity/AIOracle.sol/AIOracle.json").abi,
    deployer
  );
  await (await aiOracle.setZKMLProcessor(zkmlProcessorAddress)).wait();
  console.log("✅ AIOracle.setZKMLProcessor() 完成");
  
  // 设置 ComputeMarket 的治理合约
  const computeMarket = new ethers.Contract(
    computeMarketAddress,
    require("../artifacts/contracts/solidity/ComputeMarket.sol/ComputeMarket.json").abi,
    deployer
  );
  await (await computeMarket.setGovernance(governanceAddress)).wait();
  console.log("✅ ComputeMarket.setGovernance() 完成");
  
  // ========== 保存部署结果 ==========
  
  console.log("\n📝 保存部署结果...");
  
  const deploymentResult = {
    network: XUL_NETWORK,
    deployer: deployer.address,
    timestamp: new Date().toISOString(),
    phase2: {
      StakingVault: deployedContracts["StakingVault"],
      Governance: deployedContracts["Governance"],
    },
    phase3: {
      Treasury: deployedContracts["Treasury"],
      POWEREngine: deployedContracts["POWEREngine"],
    },
    phase4: {
      DataRegistry: deployedContracts["DataRegistry"],
      ModelRegistry: deployedContracts["ModelRegistry"],
    },
    phase5: {
      ZKMLProcessor: deployedContracts["ZKMLProcessor"],
      AIOracle: deployedContracts["AIOracle"],
      ComputeMarket: deployedContracts["ComputeMarket"],
    },
  };
  
  fs.writeFileSync(
    "./deployment-results.json",
    JSON.stringify(deploymentResult, null, 2)
  );
  
  console.log("\n✅ 所有合约部署完成!");
  console.log("\n📋 部署结果:");
  console.log("   Phase 2 (Staking & Governance):");
  console.log(`   - StakingVault: ${stakingVaultAddress}`);
  console.log(`   - Governance: ${governanceAddress}`);
  console.log("\n   Phase 3 (Treasury & POWER):");
  console.log(`   - Treasury: ${treasuryAddress}`);
  console.log(`   - POWEREngine: ${powerEngineAddress}`);
  console.log("\n   Phase 4 (Ecosystem):");
  console.log(`   - DataRegistry: ${dataRegistryAddress}`);
  console.log(`   - ModelRegistry: ${modelRegistryAddress}`);
  console.log("\n   Phase 5 (AI):");
  console.log(`   - ZKMLProcessor: ${zkmlProcessorAddress}`);
  console.log(`   - AIOracle: ${aiOracleAddress}`);
  console.log(`   - ComputeMarket: ${computeMarketAddress}`);
  console.log("\n📄 结果已保存到 deployment-results.json");
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error("❌ 部署失败:", error);
    process.exit(1);
  });
