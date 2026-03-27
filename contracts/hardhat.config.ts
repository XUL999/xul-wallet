import { HardhatUserConfig } from "hardhat/config";
import "@nomicfoundation/hardhat-toolbox";
import * as dotenv from "dotenv";

// 加载环境变量
dotenv.config();

const XUL_RPC_URL = process.env.XUL_RPC_URL || "https://rpc.rswl.ai";
const PRIVATE_KEY = process.env.PRIVATE_KEY || "0x0000000000000000000000000000000000000000000000000000000000000000";
const ETHERSCAN_API_KEY = process.env.ETHERSCAN_API_KEY || "";

const config: HardhatUserConfig = {
  solidity: {
    version: "0.8.30",
    settings: {
      optimizer: {
        enabled: true,
        runs: 200,
      },
    },
  },
  
  networks: {
    hardhat: {
      chainId: 9999,
    },
    xul: {
      url: XUL_RPC_URL,
      chainId: 9999,
      accounts: [PRIVATE_KEY],
    },
    xulTestnet: {
      url: process.env.XUL_TESTNET_RPC || "https://rpc-testnet.rswl.ai",
      chainId: 9998,
      accounts: [PRIVATE_KEY],
    },
  },
  
  etherscan: {
    apiKey: {
      xul: ETHERSCAN_API_KEY, // 使用 blockscout API key
    },
    customChains: [
      {
        network: "xul",
        chainId: 9999,
        urls: {
          apiURL: "https://scan.rswl.ai/api",
          browserURL: "https://scan.rswl.ai",
        },
      },
    ],
  },
  
  gasReporter: {
    enabled: process.env.REPORT_GAS === "true",
    currency: "USD",
    coinmarketcap: process.env.COINMARKETCAP_API_KEY,
  },
  
  paths: {
    sources: "./solidity",
    tests: "./test",
    cache: "./cache",
    artifacts: "./artifacts",
  },
};

export default config;
