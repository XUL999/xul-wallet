# XUL Wallet 智能合约部署指南

> 最后更新: 2026-03-24 14:40 GMT+8

---

## 📁 合约文件位置

所有合约已保存在：
```
C:\Users\31230\.qclaw\workspace\xul-wallet\contracts\
├── POWEREngine.sol     # 1. 先部署这个
├── StakingVault.sol    # 2. 第二个部署
├── Governance.sol      # 3. 第三个部署
└── Treasury.sol        # 4. 最后部署
```

---

## 🚀 Remix IDE 部署步骤

### 步骤 1：打开 Remix IDE
访问：https://remix.ethereum.org

### 步骤 2：创建文件
1. 点击左侧 "File Explorers"
2. 点击 "New File"
3. 输入文件名：`POWEREngine.sol`
4. 复制对应合约代码粘贴

### 步骤 3：编译
1. 点击左侧 "Solidity Compiler"
2. 选择版本：**0.8.30**
3. 点击 **Compile POWEREngine.sol**

### 步骤 4：部署
1. 点击左侧 "Deploy & Run Transactions"
2. Environment 选择：**Injected Provider - MetaMask**
3. 确保 MetaMask 已连接 XUL Chain (Chain ID: 12309)
4. 点击 **Deploy**
5. MetaMask 确认交易

### 步骤 5：记录地址
部署成功后：
1. 点击合约旁边的 **复制按钮** 复制地址
2. 保存到下面的记录表

---

## 📋 部署顺序和地址记录

### 部署顺序
```
1. POWEREngine.sol   → 地址: 0x___________
2. StakingVault.sol  → 地址: 0x___________
3. Governance.sol    → 地址: 0x___________
4. Treasury.sol      → 地址: 0x___________
```

### 部署后配置
每个合约部署后需要调用以下配置函数：

#### 1. POWEREngine 配置
- `setFeeRecipient(你的钱包地址)`
- `setGovernance(Governance合约地址)`

#### 2. StakingVault 配置
- `setGovernance(Governance合约地址)`

#### 3. Governance 配置
- `setStakingVault(StakingVault合约地址)`
- `setTreasury(Treasury合约地址)`

#### 4. Treasury 配置
- `setGovernance(Governance合约地址)`
- `setStakingVault(StakingVault合约地址)`

---

## 🔧 MetaMask XUL Chain 配置

如果你还没有添加 XUL Chain 到 MetaMask：

| 设置项 | 值 |
|--------|-----|
| 网络名称 | XUL Chain |
| RPC URL | https://pro.rswl.ai |
| 链 ID | 12309 |
| 符号 | XUL |
| 区块浏览器 | https://scan.rswl.ai |

---

## ⚠️ 重要提示

1. **Gas 费用**：大约需要 0.02-0.05 XUL 部署所有合约
2. **当前余额**：1 XUL（足够部署）
3. **部署者地址**：0xC2F803f72033210718dbF150301b5A88Bb2C12CC
4. **验证合约**：部署后在 https://scan.rswl.ai 验证源代码

---

## ✅ 完成后

部署完成后，请告诉我：
1. 每个合约的地址
2. 任何错误信息（如果有）

我会帮你更新配置文件和文档！
