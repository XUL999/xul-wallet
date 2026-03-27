/**
 * XUL 智能合约 V2 编译脚本
 * 可升级版本 + OpenZeppelin 安全标准
 */

const fs = require('fs');
const path = require('path');
const { execSync } = require('child_process');

const CONTRACTS = {
    'proxy/StakingVaultV2.sol': 'StakingVaultV2',
    'proxy/GovernanceV2.sol': 'GovernanceV2', 
    'proxy/TreasuryV2.sol': 'TreasuryV2',
    'proxy/ProxyDeployer.sol': 'XULProxyDeployer'
};

const OUTPUT_DIR = path.join(__dirname, '..', 'compiled_v2');

console.log('🛡️  XUL 智能合约 V2 编译');
console.log('='.repeat(50));
console.log('安全特性: UUPS | ReentrancyGuard | Pausable | Ownable');
console.log('');

// 确保输出目录存在
if (!fs.existsSync(OUTPUT_DIR)) {
    fs.mkdirSync(OUTPUT_DIR, { recursive: true });
}

// 编译每个合约
const compiled = {};

for (const [filePath, contractName] of Object.entries(CONTRACTS)) {
    console.log(`📦 编译 ${contractName}...`);
    
    try {
        const fullPath = path.join(__dirname, 'contracts', filePath);
        
        // 使用 solc 编译
        const output = execSync(
            `npx solc --bin --abi --optimize --optimize-runs 200 ${fullPath}`,
            { cwd: path.join(__dirname, 'xul-wallet') }
        );
        
        console.log(`   ✅ ${contractName} 编译成功`);
        
        // 解析输出并保存
        const outputStr = output.toString();
        
        // 保存 ABI
        const abiMatch = outputStr.match(/=== ABI for (.*?) ===([\s\S]*?)(?====|$)/);
        if (abiMatch) {
            const abiFile = path.join(OUTPUT_DIR, `${contractName}.abi`);
            fs.writeFileSync(abiFile, abiMatch[2].trim());
            console.log(`   📄 ABI: ${path.basename(abiFile)}`);
        }
        
    } catch (e) {
        console.log(`   ❌ ${contractName} 编译失败`);
        console.log(`   错误: ${e.message}`);
    }
}

console.log('');
console.log('='.repeat(50));
console.log('💡 提示: 使用 Remix IDE 部署更稳定');
console.log('📍 源码位置: xul-wallet/contracts/proxy/');
console.log('');
