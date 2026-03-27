# XUL 智能合约

XUL 生态智能合约代码和部署配置。

## 📁 目录结构

```
contracts/
├── README.md              # 本文件
├── full-config.ts         # 完整合约配置
├── hardhat.config.ts      # Hardhat 配置
├── .env.example          # 环境变量模板
├── DEPLOY.md              # 部署指南
│
├── solidity/              # Solidity 合约源码
│   ├── StakingVault.sol  # ✅ 质押合约
│   ├── Governance.sol    # ✅ 治理合约
│   ├── Treasury.sol      # ✅ 金库合约
│   └── POWEREngine.sol    # ✅ POWER 引擎
│
├── scripts/               # 部署脚本
│   └── deploy.ts         # 主部署脚本
│
└── artifacts/           # 编译输出（部署后生成）
```

## 📋 合约状态

| 合约 | 文件 | 状态 | 部署状态 |
|------|------|------|---------|
| StakingVault | `StakingVault.sol` | ✅ 完成 | ⏳ 待部署 |
| Governance | `Governance.sol` | ✅ 完成 | ⏳ 待部署 |
| Treasury | `Treasury.sol` | ✅ 完成 | ⏳ 待部署 |
| POWEREngine | `POWEREngine.sol` | ✅ 完成 | ⏳ 待部署 |

## 🔧 开发命令

```bash
# 安装依赖
npm install

# 编译合约
npx hardhat compile

# 运行测试
npx hardhat test

# 部署到测试网
npx hardhat run scripts/deploy.ts --network xulTestnet

# 部署到主网
npx hardhat run scripts/deploy.ts --network xul

# 验证合约
npx hardhat verify --network xul <address> <args>
```

## 📚 合约文档

### StakingVault.sol
- 质押 XUL 获取奖励
- 支持自定义锁定期
- 支持委托质押
- 年化收益率可调

### Governance.sol
- 提案创建和投票
- 委托投票
- 时间锁执行
- 集成 StakingVault

### Treasury.sol
- Grant 批准和管理
- 多币种支持
- 治理控制

### POWEREngine.sol
- XUL 销毁铸造 POWER
- 动态铸造率
- 服务支付
- 费用销毁

## 🔗 资源链接

- [部署指南](./DEPLOY.md)
- [scan.rswl.ai](https://scan.rswl.ai)
- [Hardhat 文档](https://hardhat.org/docs)

---

*最后更新: 2026-03-22*
