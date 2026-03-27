# XUL Chain

**主权 AI · 可验公链 · 演化生态**

> XUL — 让 AI 主权回归用户，让链上治理真实可信

[![Chain ID](https://img.shields.io/badge/Chain%20ID-12309-blue)](https://scan.rswl.ai)
[![Status](https://img.shields.io/badge/Status-Mainnet-green)](https://scan.rswl.ai)

## 🌟 项目简介

XUL 是全球首个基于 AI 原生理念设计的 Layer-1 公链，主张在区块链不可篡改的基础上，构建**可验证、可审计、可持续演化**的 AI 服务基础设施。

## 🎯 核心理念

### 三条核心法则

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

## 📂 目录结构

```
├── contracts/           # 智能合约
│   ├── AIAgentIdentitySBT.sol    # AI Agent 身份 SBT
│   ├── StakingVault.sol          # 质押金库
│   ├── Governance.sol            # 治理合约
│   └── Treasury.sol              # 社区金库
├── docs/                # 文档
└── README.md           # 本文件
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

## 🥩 StakingVault 质押合约

**地址**: `0x7D832A8E9CF48a8D1779f8ACB80Ca87e1736B93`

**参数**:
- 年化收益率: 25%
- 最小质押量: 100 XUL
- 解锁期: 14 天

**功能**:
- `stake()` - 质押 XUL
- `unstake()` - 解除质押（14天后）
- `calculateReward()` - 计算收益
- `getStakeInfo()` - 查询质押信息

## 🤝 贡献

欢迎提交 Issue 和 Pull Request！

## 📄 许可证

MIT License

---

**© 2026 XUL Chain**
