# XUL Wallet 智能合约部署指南

> 最后更新: 2026-03-24

---

## 📋 部署前准备

### 1. 必需信息

| 项目 | 值 |
|------|-----|
| **Chain ID** | 12309 |
| **RPC URL** | https://pro.rswl.ai |
| **区块浏览器** | https://scan.rswl.ai |
| **部署者地址** | 需要你提供 |
| **部署者私钥** | 需要你提供（保密！） |

### 2. 部署顺序

```
1. POWEREngine.sol      ← 最基础，其他合约依赖它
2. StakingVault.sol     ← 需要 XUL Token 地址
3. Governance.sol       ← 需要 StakingVault 地址
4. Treasury.sol         ← 需要 Governance 地址
```

---

## 🚀 部署方式选择

### 方式 A：使用 Remix（推荐 - 无需本地环境）

#### 步骤 1：打开 Remix
访问：https://remix.ethereum.org

#### 步骤 2：创建文件
1. 点击 "Create New File"
2. 创建 `POWEREngine.sol`
3. 复制下面的合约代码

#### 步骤 3：编译
1. 点击 "Solidity Compiler"
2. 选择版本 `0.8.30`
3. 点击 "Compile POWEREngine.sol"

#### 步骤 4：部署
1. 点击 "Deploy & Run Transactions"
2. 选择 "Injected Provider - MetaMask"
3. 连接 MetaMask 到 XUL Chain
4. 选择合约 "POWEREngine"
5. 点击 "Deploy"
6. 在 MetaMask 中确认交易

#### 步骤 5：记录地址
部署成功后，复制合约地址到下面的表格

---

## 📝 合约代码

### POWEREngine.sol

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

/**
 * @title POWEREngine
 * @dev POWER 代币铸造/销毁引擎 - Phase 3
 */
contract POWEREngine {
    
    // ============ 状态变量 ============
    
    /// @notice POWER 代币地址
    address public powerToken;
    
    /// @notice XUL 代币地址（原生）
    address public xulToken;
    
    /// @notice 管理员
    address public admin;
    
    /// @notice 治理合约
    address public governance;
    
    /// @notice 当前铸造率 (1 XUL = ? POWER)
    uint256 public mintRate;
    
    /// @notice 每笔交易的销毁比例 (e.g., 2000 = 20%)
    uint256 public burnShare;
    
    /// @notice 销毁地址
    address public burnAddress;
    
    /// @notice 费用接收地址
    address public feeRecipient;
    
    // ============ 事件 ============
    
    event POWERMinted(
        address indexed user,
        uint256 xulBurned,
        uint256 powerMinted
    );
    
    event POWERBurned(
        address indexed from,
        uint256 amount,
        uint256 fee
    );
    
    event MintRateUpdated(uint256 newRate);
    
    event ServicePaid(
        address indexed user,
        address indexed provider,
        uint256 amount,
        bytes32 serviceId
    );
    
    // ============ 构造函数 ============
    
    constructor() {
        admin = msg.sender;
        mintRate = 1000; // 1 XUL = 1000 POWER
        burnShare = 2000; // 20%
        burnAddress = 0x000000000000000000000000000000000000dEaD;
        feeRecipient = msg.sender;
    }
    
    // ============ 铸造功能 ============
    
    /**
     * @notice 铸造 POWER（销毁 XUL）
     * @param _xulAmount XUL 数量
     * @return powerAmount 铸造的 POWER 数量
     */
    function mintPOWER(uint256 _xulAmount) external payable returns (uint256 powerAmount) {
        require(_xulAmount >= 1 * 10**18, "Amount too small"); // 最少 1 XUL
        require(msg.value == _xulAmount, "XUL amount mismatch");
        
        // 计算 POWER 数量
        powerAmount = (_xulAmount * mintRate) / 1;
        
        // 销毁 XUL（发送到销毁地址）
        (bool success, ) = payable(burnAddress).call{value: _xulAmount}("");
        require(success, "XUL transfer failed");
        
        emit POWERMinted(msg.sender, _xulAmount, powerAmount);
        return powerAmount;
    }
    
    /**
     * @notice 设置铸造率
     */
    function setMintRate(uint256 _newRate) external {
        require(msg.sender == admin || msg.sender == governance, "Not authorized");
        mintRate = _newRate;
        emit MintRateUpdated(_newRate);
    }
    
    /**
     * @notice 设置销毁比例
     */
    function setBurnShare(uint256 _newShare) external {
        require(msg.sender == admin || msg.sender == governance, "Not authorized");
        require(_newShare <= 5000, "Max 50%");
        burnShare = _newShare;
    }
    
    /**
     * @notice 设置费用接收地址
     */
    function setFeeRecipient(address _recipient) external {
        require(msg.sender == admin, "Not admin");
        feeRecipient = _recipient;
    }
    
    /**
     * @notice 设置治理合约
     */
    function setGovernance(address _governance) external {
        require(msg.sender == admin, "Not admin");
        governance = _governance;
    }
}
```

---

## 📊 部署地址记录

部署完成后，填写下表：

| 合约 | 地址 | 部署时间 | 状态 |
|------|------|---------|------|
| POWEREngine | `0x...` | | ⏳ |
| StakingVault | `0x...` | | ⏳ |
| Governance | `0x...` | | ⏳ |
| Treasury | `0x...` | | ⏳ |

---

## ⚠️ 重要提示

1. **私钥安全** — 永远不要在公开地方分享私钥
2. **Gas 费用** — 确保部署者账户有足够的 XUL 支付 Gas
3. **验证合约** — 部署后在 scan.rswl.ai 验证合约代码
4. **初始化** — 部署后需要初始化合约参数

---

## 🔗 相关链接

- Remix IDE: https://remix.ethereum.org
- XUL 浏览器: https://scan.rswl.ai
- XUL RPC: https://pro.rswl.ai

---

## 📞 需要帮助？

如果部署过程中遇到问题，请提供：
1. 错误信息
2. 合约地址（如果已部署）
3. 交易哈希（如果有）
