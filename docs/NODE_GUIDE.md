# 成为 XUL Chain 节点指南

> 最后更新: 2026-03-24

---

## 🖥️ 节点类型

### 1. 全节点（Full Node）
- ✅ 不需要质押
- ✅ 可以验证交易和区块
- ✅ 支持钱包和 DApp
- ❌ 不能参与共识（出块）

### 2. 验证者节点（Validator）
- ✅ 参与区块生产
- ✅ 获得区块奖励
- ❌ 需要质押 XUL 代币
- ❌ 需要技术能力

---

## 🚀 成为全节点

### 最低配置要求

| 配置项 | 最低要求 | 推荐配置 |
|--------|---------|---------|
| CPU | 4 核 | 8 核 |
| 内存 | 8 GB | 16 GB |
| 硬盘 | 500 GB SSD | 1 TB SSD |
| 带宽 | 10 Mbps | 100 Mbps |
| 系统 | Linux (Ubuntu 20.04+) | Linux |

### 步骤 1：服务器准备

你有一台服务器：`8.148.250.153:26107`（宝塔面板）

### 步骤 2：安装节点软件

XUL Chain 基于 Ethereum，可以使用以下客户端：

#### 选项 A：Geth（Go Ethereum）
```bash
# 下载 Geth
wget https://gethstore.blob.core.windows.net/builds/geth-linux-amd64-1.13.0.tar.gz

# 解压
tar -xzf geth-linux-amd64-1.13.0.tar.gz

# 运行节点
./geth --xul --syncmode "snap" --http --http.addr "0.0.0.0" --http.port 8545
```

#### 选项 B：使用 Docker（推荐）
```bash
# 安装 Docker
curl -fsSL https://get.docker.com | sh

# 运行 Ethereum 节点
docker run -d --name xul-node \
  -p 8545:8545 -p 30303:30303 \
  ethereum/client-go:latest \
  --xul --syncmode "snap" --http
```

---

## 🎯 成为验证者（Validator）

### 要求
1. 质押一定数量的 XUL 代币
2. 运行稳定的服务器
3. 24/7 在线
4. 技术能力维护节点

### 质押数量
- 需要咨询 XUL 官方团队获取具体质押要求

---

## 📋 下一步

1. **确认节点类型**：你想成为全节点还是验证者？
2. **准备服务器**：你有云服务器吗？
3. **联系官方**：获取 XUL Chain 具体的节点配置参数

---

## 💡 建议

对于初期，建议：
1. **先用钱包** - 测试 POWE R铸造和转账功能
2. **再考虑节点** - 等项目稳定后再运行节点
3. **咨询官方** - 加入 XUL Discord/Telegram 群获取最新节点文档

---

## 📞 联系 XUL 官方

- Discord: https://discord.gg/kkwqHEgu8
- Telegram: https://t.me/moonloong

---

**你想先运行哪种节点？或者我们先继续完成合约部署？**
