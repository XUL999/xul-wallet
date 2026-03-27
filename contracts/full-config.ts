/**
 * XUL Wallet - 完整合约配置
 * 基于 XUL 代币经济参数文档 + scan.rswl.ai 链上数据
 * 最后更新: 2026-03-22
 */

// ============== 网络配置 ==============
export const XUL_NETWORK = {
  chainId: 9999,
  chainIdHex: '0x270F',
  chainName: 'XUL Chain',
  rpcUrl: 'https://rpc.rswl.ai',
  blockExplorer: 'https://scan.rswl.ai',
  symbol: 'XUL',
  decimals: 18,
};

// ============== 代币配置 ==============

// XUL 治理代币
export const XUL = {
  name: 'XUL',
  symbol: 'XUL',
  decimals: 18,
  totalSupply: 1_000_000_000n * 10n ** 18n, // 10亿
  
  // 分配
  allocation: {
    community: { amount: 500_000_000n, percent: 50, vesting: '10年线性释放' },
    team: { amount: 150_000_000n, percent: 15, vesting: '6月锁+36月释放' },
    investors: { amount: 150_000_000n, percent: 15, vesting: '6月锁+24月释放' },
    treasury: { amount: 150_000_000n, percent: 15, vesting: '治理控制' },
    publicSale: { amount: 50_000_000n, percent: 5, vesting: '100%释放' },
  },
};

// POWER 效用代币
export const POWER = {
  name: 'Power',
  symbol: 'Power',
  decimals: 18,
  initialSupply: 0n,
  
  // 铸造参数
  mintRatio: 1000, // 1 XUL = 1000 POWER
  burnFeeRate: 0.2, // 20%
  
  // 已确认合约地址
  confirmedAddress: '0x2222E9644CD033AeD841434f149f787c32c3aB54',
};

// ============== 合约地址配置 ==============
export const CONTRACTS = {
  
  // ---- 生态钱包地址 ----
  
  /** 社区激励与发展钱包 ✅ 已确认 */
  COMMUNITY_WALLET: {
    address: '0x579a2FCf49425e6E78548d792e6e73EA267A37a8',
    name: 'Community Incentive & Ecosystem',
    description: '社区激励与生态发展钱包（50%分配，5亿XUL）',
    balance: '499,999,997.999937 XUL',
    allocation: '50% 社区激励池',
    vesting: '线性释放，10年（120个月）',
    type: 'EOA',
    transactions: 0,
    deployed: true,
    verified: true,
    explorerUrl: 'https://scan.rswl.ai/address/0x579a2FCf49425e6E78548d792e6e73EA267A37a8',
  },
  
  /** 早期投资者钱包 ✅ 已确认 */
  INVESTORS_WALLET: {
    address: '0x5fEa37119A0B0BEF7FA2972D01B7CF65C5E79007',
    name: 'Early Investors',
    description: '早期投资者钱包（15%分配，1.5亿XUL）',
    balance: '150,000,002 XUL',
    allocation: '15% 早期投资者',
    vesting: '6个月锁定期，之后线性释放24个月',
    type: 'EOA',
    transactions: 4,
    deployed: true,
    verified: true,
    explorerUrl: 'https://scan.rswl.ai/address/0x5fEa37119A0B0BEF7FA2972D01B7CF65C5E79007',
  },
  
  /** 核心团队与贡献者钱包 ✅ 已确认 */
  TEAM_WALLET: {
    address: '0x7ed5478C79e36b5259a7E847FCBcD006399488bE',
    name: 'Core Team & Contributors',
    description: '核心团队与贡献者钱包（15%分配，1.5亿XUL）',
    balance: '149,999,999 XUL',
    allocation: '15% 核心团队与贡献者',
    vesting: '6个月锁定期，之后线性释放36个月',
    type: 'EOA',
    transactions: 1,
    deployed: true,
    verified: true,
    explorerUrl: 'https://scan.rswl.ai/address/0x7ed5478C79e36b5259a7E847FCBcD006399488bE',
  },
  
  /** 基金会金库 ✅ 已确认 */
  TREASURY_WALLET: {
    address: '0xD5fCECfA111619024B761Fb7FB0B2300bFafa720',
    name: 'Foundation Treasury',
    description: '基金会金库（15%分配，1.5亿XUL）',
    balance: '149,999,999 XUL',
    allocation: '15% 基金会金库',
    vesting: '社区治理控制释放',
    type: 'EOA',
    transactions: 0,
    deployed: true,
    verified: true,
    explorerUrl: 'https://scan.rswl.ai/address/0xD5fCECfA111619024B761Fb7FB0B2300bFafa720',
  },
  
  /** 公开销售钱包 ✅ 已确认 */
  PUBLIC_SALE_WALLET: {
    address: '0xdE4A82088B5635F6894647A99c0E5282efCC4bbb',
    name: 'Public Sale',
    description: '公开销售钱包（5%分配，5000万XUL）',
    balance: '24,999,989 XUL',
    allocation: '5% 公开销售',
    vesting: '100%释放（网络启动时）',
    type: 'EOA',
    transactions: 0,
    deployed: true,
    verified: true,
    explorerUrl: 'https://scan.rswl.ai/address/0xdE4A82088B5635F6894647A99c0E5282efCC4bbb',
  },
  
  // ---- 代币合约 ----
  
  /** XUL 治理代币合约 */
  XUL_TOKEN: {
    address: '', // 待部署后确认
    name: 'XULToken',
    description: 'XUL 治理代币，ERC-20 兼容，可扩展治理功能',
    deployed: false,
  },
  
  /** POWER 代币合约 */
  POWER_TOKEN: {
    address: '0x2222E9644CD033AeD841434f149f787c32c3aB54',
    name: 'Power',
    description: 'POWER 效用代币，动态铸造/销毁',
    deployed: true,
    verified: true,
  },
  
  /** POWER 铸造/销毁引擎 */
  POWER_ENGINE: {
    address: '', // 待部署后确认
    name: 'POWEREngine',
    description: 'POWER 铸造/销毁核心引擎',
    functions: {
      mintPOWER: 'function mintPOWER(uint256 xulAmount) external returns (uint256 powerAmount)',
      burn: 'function burn(uint256 amount) external',
      payForService: 'function payForService(address provider, uint256 powerAmount, bytes32 serviceId) external',
    },
    events: {
      POWERMinted: 'event POWERMinted(address indexed user, uint256 xulBurned, uint256 powerMinted)',
      POWERBurned: 'event POWERBurned(address indexed from, uint256 amount, uint256 fee)',
    },
    deployed: false,
  },
  
  // ---- 质押合约 ----
  
  /** 质押金库 */
  STAKING_VAULT: {
    address: '', // 待部署后确认
    name: 'StakingVault',
    description: 'XUL 质押合约，支持委托质押',
    params: {
      minStakeAmount: '待治理投票决定',
      unbondingPeriod: '14-30天 (可配置)',
      supportsDelegation: true,
    },
    functions: {
      stake: 'function stake(uint256 amount, uint256 lockPeriod) external',
      unstake: 'function unstake(uint256 stakeId) external',
      claimReward: 'function claimReward(uint256 stakeId) external',
      getStakeInfo: 'function getStakeInfo(uint256 stakeId) view returns (uint256 amount, uint256 unlockTime, uint256 reward)',
    },
    events: {
      Staked: 'event Staked(address indexed user, uint256 amount, uint256 unlockTime)',
      Unstaked: 'event Unstaked(address indexed user, uint256 amount)',
      RewardPaid: 'event RewardPaid(address indexed user, uint256 reward)',
    },
    deployed: false,
  },
  
  /** 罚没合约 */
  SLASHING: {
    address: '', // 待部署
    name: 'Slashing',
    description: '验证者罚没合约',
    params: {
      zkmlFault: { min: 0.2, max: 0.5 }, // 20-50%
      doubleSign: 1.0, // 100%
      offline: { min: 0.01, max: 0.05 }, // 1-5%
      distribution: { burn: 0.5, incentivePool: 0.3, reporter: 0.2 },
    },
    events: {
      Slashed: 'event Slashed(address indexed validator, uint256 amount, string reason)',
    },
    deployed: false,
  },
  
  // ---- 治理合约 ----
  
  /** 治理合约 */
  GOVERNANCE: {
    address: '', // 待部署后确认
    name: 'Governance',
    description: '链上治理合约',
    params: {
      voteWeight: '1 XUL = 1 票',
      proposalThreshold: 10_000_000n * 10n ** 18n, // 1% 总供应量
      supportThreshold: 0.66, // 66%
      participationThreshold: 0.50, // 50%
      timeLock: 7 * 24 * 60 * 60, // 7天
    },
    functions: {
      createProposal: 'function createProposal(string memory description, bytes memory callData, address target) external returns (uint256 proposalId)',
      vote: 'function vote(uint256 proposalId, bool support) external',
      delegate: 'function delegate(address delegatee) external',
      getVotes: 'function getVotes(address account) view returns (uint256)',
      executeProposal: 'function executeProposal(uint256 proposalId) external',
    },
    events: {
      ProposalCreated: 'event ProposalCreated(uint256 indexed proposalId, address indexed proposer)',
      Voted: 'event Voted(address indexed voter, uint256 indexed proposalId, bool support)',
      ProposalExecuted: 'event ProposalExecuted(uint256 indexed proposalId)',
    },
    deployed: false,
  },
  
  // ---- 金库合约 ----
  
  /** 社区金库 */
  TREASURY: {
    address: '', // 待部署后确认
    name: 'Treasury',
    description: '社区金库，由 XUL 持有者治理',
    functions: {
      approveGrant: 'function approveGrant(address recipient, uint256 amount, string memory description) external',
      claimGrant: 'function claimGrant(uint256 grantId) external',
      getBalance: 'function getBalance() view returns (uint256)',
    },
    events: {
      GrantApproved: 'event GrantApproved(uint256 indexed grantId, address indexed recipient, uint256 amount)',
      GrantClaimed: 'event GrantClaimed(uint256 indexed grantId, address indexed recipient, uint256 amount)',
    },
    deployed: false,
  },
  
  // ---- 支付合约 ----
  
  /** XUL 支付合约 */
  XUL_PAYMENT: {
    address: '0x6BF2CE82a99a5C90178C4Ec00c94D71063f6951e',
    name: 'xulPayment',
    description: 'XUL 网络支付合约',
    functions: {
      payment: 'function payment(address to, uint256 amount) returns (bool)',
    },
    deployed: true,
    verified: true,
  },
  
  // ---- 生态合约 ----
  
  /** 数据注册表 */
  DATA_REGISTRY: {
    address: '',
    name: 'DataRegistry',
    description: '数据资产注册，支持 SBT 灵魂绑定代币',
    functions: {
      registerData: 'function registerData(bytes32 dataHash, string memory metadata) external returns (uint256 dataId)',
      authorizeData: 'function authorizeData(uint256 dataId, address aiAgent, bytes32 purpose) external returns (uint256 authId)',
      claimReward: 'function claimReward(uint256 authId) external',
    },
    deployed: false,
  },
  
  /** 模型注册表 */
  MODEL_REGISTRY: {
    address: '',
    name: 'ModelRegistry',
    description: 'AI 模型资产注册',
    functions: {
      registerModel: 'function registerModel(bytes32 modelHash, string memory metadata) external returns (uint256 modelId)',
      updateModel: 'function updateModel(uint256 modelId, bytes32 newHash)',
      setPermissions: 'function setPermissions(uint256 modelId, address user, uint256 permissions)',
    },
    deployed: false,
  },
  
  // ---- AI 相关合约 (Phase 3) ----
  
  /** ZKML 协处理器 */
  ZKML_PROCESSOR: {
    address: '',
    name: 'ZKMLProcessor',
    description: '零知识机器学习验证层',
    functions: {
      submitProof: 'function submitProof(bytes32 inputHash, bytes calldata proof, bytes32 outputHash) external',
      verifyProof: 'function verifyProof(bytes32 inputHash, bytes calldata proof) view returns (bool)',
    },
    deployed: false,
  },
  
  /** AI 预言机 */
  AI_ORACLE: {
    address: '',
    name: 'AIOracle',
    description: '去中心化 AI 预言机网络',
    functions: {
      submitAIResult: 'function submitAIResult(bytes32 requestId, bytes32 resultHash) external',
      verifyResult: 'function verifyResult(bytes32 requestId, bytes32 resultHash) view returns (bool)',
    },
    deployed: false,
  },
  
  /** 算力市场 */
  COMPUTE_MARKET: {
    address: '',
    name: 'ComputeMarket',
    description: '混合算力市场',
    functions: {
      postTask: 'function postTask(bytes32 taskHash, uint256 reward, uint8 sourceType) external returns (uint256 taskId)',
      acceptTask: 'function acceptTask(uint256 taskId) external',
      completeTask: 'function completeTask(uint256 taskId, bytes32 resultHash) external',
    },
    deployed: false,
  },
};

// ============== 完整 ABI 库 ==============

export const ABIS = {
  
  // XUL Token ABI
  XUL_TOKEN: [
    // ERC20 标准
    'function name() view returns (string)',
    'function symbol() view returns (string)',
    'function decimals() view returns (uint8)',
    'function totalSupply() view returns (uint256)',
    'function balanceOf(address account) view returns (uint256)',
    'function transfer(address to, uint256 amount) returns (bool)',
    'function allowance(address owner, address spender) view returns (uint256)',
    'function approve(address spender, uint256 amount) returns (bool)',
    'function transferFrom(address from, address to, uint256 amount) returns (bool)',
    
    // ERC20 事件
    'event Transfer(address indexed from, address indexed to, uint256 value)',
    'event Approval(address indexed owner, address indexed spender, uint256 value)',
    
    // 治理扩展
    'function delegate(address delegatee) external',
    'function delegateBySig(address delegatee, uint256 nonce, uint256 expiry, uint8 v, bytes32 r, bytes32 s) external',
    'function getVotes(address account) view returns (uint256)',
    'function getPastVotes(address account, uint256 blockNumber) view returns (uint256)',
    'event DelegateChanged(address indexed delegator, address indexed fromDelegate, address indexed toDelegate)',
    'event DelegateVotesChanged(address indexed delegate, uint256 previousBalance, uint256 newBalance)',
  ],
  
  // POWER Token ABI
  POWER_TOKEN: [
    // ERC20 标准
    'function name() view returns (string)',
    'function symbol() view returns (string)',
    'function decimals() view returns (uint8)',
    'function totalSupply() view returns (uint256)',
    'function balanceOf(address account) view returns (uint256)',
    'function transfer(address to, uint256 amount) returns (bool)',
    'function allowance(address owner, address spender) view returns (uint256)',
    'function approve(address spender, uint256 amount) returns (bool)',
    'function transferFrom(address from, address to, uint256 amount) returns (bool)',
    
    // ERC20 事件
    'event Transfer(address indexed from, address indexed to, uint256 value)',
    'event Approval(address indexed owner, address indexed spender, uint256 value)',
    
    // POWER 自定义
    'function TOTAL_SUPPLY() view returns (uint256)',
    'function rate() view returns (uint256)',
    'function minMintAmount() view returns (uint256)',
    'function isPenMint() view returns (bool)',
    'function inAddress() view returns (address)',
    'function userMintCount(address) view returns (uint256)',
    'function mint(uint256 value) returns (uint256)',
    
    // 铸造事件
    'event Mint(address indexed user, uint256 value, uint256 amount, uint256 time)',
  ],
  
  // POWEREngine ABI
  POWER_ENGINE: [
    'function mintPOWER(uint256 xulAmount) external returns (uint256 powerAmount)',
    'function burn(uint256 amount) external',
    'function payForService(address provider, uint256 powerAmount, bytes32 serviceId) external',
    'function getMintRate() view returns (uint256)',
    'function adjustMintRate(uint256 newRate) external',
    'event POWERMinted(address indexed user, uint256 xulBurned, uint256 powerMinted)',
    'event POWERBurned(address indexed from, uint256 amount, uint256 fee)',
  ],
  
  // StakingVault ABI
  STAKING_VAULT: [
    'function stake(uint256 amount, uint256 lockPeriod) external',
    'function unstake(uint256 stakeId) external',
    'function claimReward(uint256 stakeId) external',
    'function getStakeInfo(uint256 stakeId) view returns (uint256 amount, uint256 unlockTime, uint256 reward, bool claimed)',
    'function getTotalStaked() view returns (uint256)',
    'function getAPY() view returns (uint256)',
    'event Staked(address indexed user, uint256 amount, uint256 unlockTime)',
    'event Unstaked(address indexed user, uint256 amount)',
    'event RewardPaid(address indexed user, uint256 reward)',
  ],
  
  // Governance ABI
  GOVERNANCE: [
    'function createProposal(string memory description, bytes memory callData, address target) external returns (uint256 proposalId)',
    'function vote(uint256 proposalId, bool support) external',
    'function delegate(address delegatee) external',
    'function getVotes(address account) view returns (uint256)',
    'function getProposalInfo(uint256 proposalId) view returns (string description, uint256 forVotes, uint256 againstVotes, uint256 startBlock, uint256 endBlock, bool executed)',
    'function executeProposal(uint256 proposalId) external',
    'event ProposalCreated(uint256 indexed proposalId, address indexed proposer, string description)',
    'event Voted(address indexed voter, uint256 indexed proposalId, bool support, uint256 weight)',
    'event ProposalExecuted(uint256 indexed proposalId)',
  ],
  
  // Treasury ABI
  TREASURY: [
    'function approveGrant(address recipient, uint256 amount, string memory description) external',
    'function claimGrant(uint256 grantId) external',
    'function getBalance() view returns (uint256)',
    'function getGrantInfo(uint256 grantId) view returns (address recipient, uint256 amount, bool claimed, string description)',
    'event GrantApproved(uint256 indexed grantId, address indexed recipient, uint256 amount)',
    'event GrantClaimed(uint256 indexed grantId, address indexed recipient, uint256 amount)',
  ],
};

// ============== 发展阶段配置 ==============
export const PHASES = {
  1: {
    name: 'Phase 1: MVP 核心',
    duration: '0-2年',
    goals: [
      '钱包创建/导入',
      'XUL 转账',
      'POWER 铸造/销毁',
      '基础 DEX 交易',
      'MEV 保护',
    ],
    rewards: {
      apy: { min: 0.20, max: 0.30 },
      dataMining: 0.4,
      staking: 0.4,
      governance: 0.2,
    },
  },
  2: {
    name: 'Phase 2: 生态扩展',
    duration: '2-5年',
    goals: [
      '质押与委托',
      '链上治理',
      '跨链资产桥',
      '流动性挖矿',
      'Launchpad',
    ],
    targets: {
      powerCirculation: 0.3,
      grantBudget: 0.3,
    },
  },
  3: {
    name: 'Phase 3: AI 集成',
    duration: '5-10年',
    goals: [
      'ZKML 协处理器',
      'AI 预言机网络',
      '可组合 AI 框架',
      '跨链互操作',
      '完全去中心化',
    ],
  },
};

// ============== 工具函数 ==============

/**
 * 铸造 POWER 数量计算
 */
export function calcMintPOWER(xulAmount: bigint, rate: number = 1000): bigint {
  return (xulAmount / 10n ** 18n) * BigInt(rate) * 10n ** 18n;
}

/**
 * 销毁费用计算
 */
export function calcBurnFee(amount: bigint): bigint {
  return (amount * 20n) / 100n;
}

/**
 * 格式化余额
 */
export function formatBalance(amount: bigint, decimals: number = 18): string {
  const divisor = 10n ** BigInt(decimals);
  const whole = amount / divisor;
  const fraction = amount % divisor;
  
  if (fraction === 0n) return whole.toLocaleString();
  
  const fractionStr = fraction
    .toString()
    .padStart(decimals, '0')
    .slice(0, 4)
    .replace(/0+$/, '');
  
  return `${whole.toLocaleString()}.${fractionStr}`;
}

/**
 * 获取合约部署状态摘要
 */
export function getDeploymentStatus(): { deployed: string[]; pending: string[] } {
  const deployed: string[] = [];
  const pending: string[] = [];
  
  for (const [name, contract] of Object.entries(CONTRACTS)) {
    if (contract.deployed) {
      deployed.push(`${name} (${contract.address || '已验证'})`);
    } else {
      pending.push(`${name} (${contract.name})`);
    }
  }
  
  return { deployed, pending };
}
