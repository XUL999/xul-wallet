/**
 * Xul Wallet - 合约配置
 * 从 scan.rswl.ai 获取的合约地址和 ABI
 * 最后更新: 2026-03-22
 */

export const XUL_CHAIN = {
  // Xul 主网配置
  chainId: 12309, // ✅ 已确认
  chainName: 'XUL Chain',
  rpcUrl: 'https://pro.rswl.ai', // ✅ 已确认
  blockExplorer: 'https://scan.rswl.ai',
  blockExplorerApi: 'https://scan.rswl.ai/api',
  nativeCurrency: {
    name: 'XUL',
    symbol: 'XUL',
    decimals: 18,
  },
};

export const CONTRACTS = {
  // POWER 代币合约
  POWER: {
    address: '0x2222E9644CD033AeD841434f149f787c32c3aB54' as const,
    name: 'Power',
    symbol: 'Power',
    decimals: 18,
    maxSupply: 3400,
  },
  
  // XUL 支付合约
  XUL_PAYMENT: {
    address: '0x6BF2CE82a99a5C90178C4Ec00c94D71063f6951e' as const,
    name: 'xulPayment',
  },
  
  // Staking 合约（待确认）
  STAKING_VAULT: {
    address: '' as const, // 待部署或确认
    name: 'StakingVault',
  },
  
  // POWER Engine 合约（用于铸造/销毁 POWER）
  POWER_ENGINE: {
    address: '' as const, // 可能与 POWER 合约相同
    name: 'POWEREngine',
  },
  
  // Governance 合约（待确认）
  GOVERNANCE: {
    address: '' as const,
    name: 'Governance',
  },
};

// POWER 代币 ABI（根据链上合约源码）
export const POWER_ABI = [
  // ERC20 标准方法
  'function name() view returns (string)',
  'function symbol() view returns (string)',
  'function decimals() view returns (uint8)',
  'function totalSupply() view returns (uint256)',
  'function balanceOf(address owner) view returns (uint256)',
  'function transfer(address to, uint256 amount) returns (bool)',
  'function allowance(address owner, address spender) view returns (uint256)',
  'function approve(address spender, uint256 amount) returns (bool)',
  'function transferFrom(address from, address to, uint256 amount) returns (bool)',
  
  // POWER 特有方法
  'function TOTAL_SUPPLY() view returns (uint256)',
  'function rate() view returns (uint256)',
  'function minMintAmount() view returns (uint256)',
  'function isPenMint() view returns (bool)',
  'function inAddress() view returns (address)',
  'function userMintCount(address) view returns (uint256)',
  
  // 铸造方法
  'function mint(uint256 value) returns (uint256)',
  
  // 事件
  'event Mint(address indexed user, uint256 value, uint256 amount, uint256 time)',
  'event Transfer(address indexed from, address indexed to, uint256 value)',
  'event Approval(address indexed owner, address indexed spender, uint256 value)',
];

// 支付合约 ABI（基础）
export const PAYMENT_ABI = [
  'function payment(address to, uint256 amount) returns (bool)',
];

// 类型导出
export type ContractAddress = typeof CONTRACTS[keyof typeof CONTRACTS]['address'];
export type ChainConfig = typeof XUL_CHAIN;
