# XUL 生态架构 - 三大核心入口

---

## 🏠 三大核心平台

### 1. 📊 scan.rswl.ai - 区块链浏览器
**已集成 ✅**

- **定位**: XUL Chain 区块浏览器
- **功能**: 
  - 交易查询
  - 合约浏览
  - 代币追踪
  - API 接口
- **已获取数据**:
  - POWER 代币合约: `0x2222E9644CD033AeD841434f149f787c32c3aB54`
  - xulPayment 合约: `0x6BF2CE82a99a5C90178C4Ec00c94D71063f6951e`
  - API 端点: `https://scan.rswl.ai/api`

---

### 2. 🌐 xul.rswl.ai - DApp 入口
**待集成 🔄**

- **定位**: XUL 生态 DApp 聚合入口
- **功能**:
  - Web3 DApp 连接
  - WebView 容器加载
  - window.ethereum 提供者注入
  - 生态应用导航
- **集成方式**:
  - 优化 WebView 容器加载特定页面
  - 注入 `window.ethereum` 提供者
  - 支持 Deep Link 跳转
- **钱包集成需求**:
  - [ ] 连接 DApp (wallet_connect / deep link)
  - [ ] 签名授权
  - [ ] 交易确认
  - [ ] 切换网络

---

### 3. 🤖 www.rayshine.me - AI 集成应用
**待集成 🔄**

- **定位**: Rayshine 智能系统门户
- **功能**:
  - 去中心化登录 (签名登录)
  - AI 服务市场
  - 智能设备管理
  - 设备控制与支付
- **集成方式**:
  - OAuth 2.0 + 钱包签名模式
  - 调用设备 API
- **集成需求**:
  - [ ] 钱包签名登录 (去中心化登录)
  - [ ] AI 服务选择/支付/调用
  - [ ] 设备状态看板
  - [ ] 设备控制
  - [ ] 服务结果铸造 NFT

---

## 🔗 三大平台关系图

```
                    ┌─────────────────┐
                    │   XUL Wallet    │
                    │   (移动端)       │
                    └────────┬────────┘
                             │
        ┌────────────────────┼────────────────────┐
        │                    │                    │
        ▼                    ▼                    ▼
┌───────────────┐    ┌───────────────┐    ┌───────────────┐
│ xul.rswl.ai  │    │scan.rswl.ai │    │rayshine.me  │
│   (DApp入口)  │    │  (浏览器)    │    │  (AI服务)    │
├───────────────┤    ├───────────────┤    ├───────────────┤
│ Web3 DApp    │    │ 链上数据     │    │ AI 服务市场  │
│ WebView 加载 │    │ 合约交互     │    │ 设备管理     │
│ 生态聚合     │    │ 交易追踪     │    │ NFT 铸造     │
└───────────────┘    └───────────────┘    └───────────────┘
```

---

## 📱 钱包集成方案

### 集成 xul.rswl.ai (DApp)

```typescript
// 方案 1: Deep Link
const dappUrl = 'xul://xul.rswl.ai/dapp/xxx';

// 方案 2: WebView (钱包内嵌)
import { WebView } from 'react-native-webview';

// 注入 ethereum 提供者
const injectedJavaScript = `
  window.ethereum = {
    isMetaMask: true,
    isXULWallet: true,
    request: (args) => wallet.request(args),
    on: (event, callback) => wallet.on(event, callback),
  };
`;
```

### 集成 rayshine.me (AI)

```typescript
// 签名登录流程
async function loginWithWallet() {
  // 1. 生成签名消息
  const message = `Sign this message to login to Rayshine.me\nTimestamp: ${Date.now()}`;
  
  // 2. 用户签名
  const signature = await wallet.signMessage(message);
  
  // 3. 发送到 rayshine.me
  const response = await fetch('https://www.rayshine.me/api/auth/wallet', {
    method: 'POST',
    body: JSON.stringify({
      address: wallet.address,
      signature,
      message,
    }),
  });
  
  // 4. 获取 token
  const { token, userId } = await response.json();
  return { token, userId };
}

// AI 服务支付
async function payForAIService(serviceId: string, powerAmount: bigint) {
  const contract = new ethers.Contract(POWER_ENGINE, POWER_ENGINE_ABI, wallet);
  await contract.payForService(rayshineAddress, powerAmount, serviceId);
}
```

---

## 🎯 Phase 1-3 集成规划

### Phase 1: MVP 核心
- [ ] 连接 xul.rswl.ai
- [ ] 基本交易功能

### Phase 2: 生态融合
- [ ] rayshine.me 登录
- [ ] AI 服务调用
- [ ] 设备状态查看

### Phase 3: 深度集成
- [ ] 意图授权 (AP2)
- [ ] 设备控制与支付
- [ ] NFT 铸造

---

## 🔗 平台链接汇总

| 平台 | URL | 类型 | 状态 |
|------|-----|------|------|
| 区块浏览器 | https://scan.rswl.ai | 浏览器 | ✅ 已集成 |
| DApp 入口 | https://xul.rswl.ai | DApp | 🔄 待集成 |
| AI 服务 | https://www.rayshine.me | AI | 🔄 待集成 |

---

*文档更新: 2026-03-22*
