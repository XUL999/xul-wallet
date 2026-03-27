# XUL Chain

**主权 AI · 可验公链 · 演化生态**

> XUL — 让 AI 主权回归用户，让链上治理真实可信

[![Chain ID](https://img.shields.io/badge/Chain%20ID-12309-blue)](https://scan.rswl.ai)
[![Status](https://img.shields.io/badge/Status-Mainnet-green)](https://scan.rswl.ai)

## 🌟 项目简介

XUL 是全球首个基于 AI 原生理念设计的 Layer-1 公链，主张在区块链不可篡改的基础上，构建**可验证、可审计、可持续演化**的 AI 服务基础设施。

## 🎯 核心理念

| 法则 | 描述 |
|------|------|
| **主权法则** | 数据与模型主权归用户所有 |
| **可验法则** | AI 的每一次决策，链上可追溯、可审计 |
| **演化法则** | 持续演化、适应与创造 |

## 💰 双代币经济

| 代币 | 类型 | 功能 |
|------|------|------|
| **XUL** | 治理代币 | 网络所有权、投票、质押、验证 |
| **POWER** | 效用代币 | 支付服务费、动态铸造/销毁 |

## 🔗 生态链接

| 资源 | 地址 |
|------|------|
| 区块浏览器 | https://scan.rswl.ai |
| DApp 入口 | https://xul.rswl.ai |
| AI 服务 | https://www.rayshine.me |
| Discord | https://discord.gg/kkwqHEgu8 |
| Telegram | https://t.me/moonloong |

## 📡 网络信息

| 配置 | 值 |
|------|-----|
| Chain ID | `12309` |
| RPC URL | https://pro.rswl.ai |

## 📂 合约目录

```
contracts/
├── Core/                    # 核心代币合约
│   └── POWEREngine.sol      # POWER 代币铸造引擎
├── Governance/              # 治理合约
│   ├── Governance.sol        # 治理提案
│   └── GovernanceSimple.sol  # 简化版治理
├── Finance/                 # 金融合约
│   ├── StakingVault.sol     # 质押金库
│   └── Treasury.sol         # 社区金库
├── Identity/                # 身份合约
│   ├── AIAgentIdentitySBT.sol    # AI Agent 身份 SBT
│   └── ERC8004.sol         # DID Registry (ERC-8004)
├── NFT/                     # NFT 合约
│   └── XULNFT.sol          # NFT 代币 (ERC-721)
├── DEX/                     # DEX 合约
│   └── XULDEX.sol          # 去中心化交易所
├── Bridge/                  # 跨链合约
│   └── XULBridge.sol       # 跨链桥
└── AI/                      # AI 合约
    ├── AIOracle.sol         # AI 预言机
    ├── ComputeMarket.sol    # 算力市场
    └── ...
```

## 🔐 已部署合约

| 合约 | 地址 | 功能 |
|------|------|------|
| POWER Token | `0x2222E9644CD033AeD841434f149f787c32c3aB54` | 效用代币（1 XUL = 1000 POWER） |
| xulPayment | `0x6BF2CE82a99a5C90178C4Ec00c94D71063f6951e` | 支付网关 |
| AIAgentIdentitySBT | `0x4BBC7F4f6d0c14571f58619A0125EAE056F9fD6a` | AI Agent 身份 |
| StakingVault | `0x7D832A8E9CF48a8D1779f8ACB80Ca87e1736B93` | XUL 质押（年化 25%） |
| Governance | `待部署` | 治理提案 |
| Treasury | `待部署` | 社区金库 |

## 📋 合约功能说明

### 🥩 StakingVault（已部署）
- `stake()` - 质押 XUL
- `unstake()` - 解除质押（14天后）
- `calculateReward()` - 计算收益

### 🏛️ Governance（待部署）
- `createProposal()` - 创建提案
- `castVote()` - 投票
- `executeProposal()` - 执行提案

### 💰 Treasury（待部署）
- `requestGrant()` - 申请资助
- `approveGrant()` - 批准资助
- `payGrant()` - 发放资助

### 🤖 ERC8004 DID
- `createDID()` - 创建 DID
- `setAttribute()` - 设置身份属性
- `resolveDID()` - 解析 DID

### 🖼️ XULNFT
- `mint()` - 铸造 NFT
- `transferFrom()` - 转账 NFT
- `tokenURI()` - 获取元数据

### 🔄 XULDEX
- `addLiquidity()` - 添加流动性
- `swapXULForToken()` - 交换代币

### ⛓️ XULBridge
- `bridgeTransfer()` - 发起跨链转账
- `completeTransfer()` - 完成跨链转账

## 🤝 贡献

欢迎提交 Issue 和 Pull Request！

## 📄 许可证

MIT License

---

**© 2026 XUL Chain**
