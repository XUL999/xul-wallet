#!/usr/bin/env python3
"""查询 XUL Chain 上的合约列表"""
import json
import urllib.request

RPC_URL = 'https://pro.rswl.ai'

def rpc_call(method, params=[]):
    payload = json.dumps({
        'jsonrpc': '2.0',
        'method': method,
        'params': params,
        'id': 1
    }).encode()
    req = urllib.request.Request(
        RPC_URL,
        data=payload,
        headers={'Content-Type': 'application/json'}
    )
    with urllib.request.urlopen(req, timeout=10) as response:
        return json.loads(response.read())

def main():
    print("=" * 60)
    print("XUL Chain 合约查询")
    print("=" * 60)

    # 获取最新区块
    block = rpc_call('eth_blockNumber')
    latest = int(block['result'], 16)
    print(f"\n最新区块: {latest}")

    # 扫描最近的区块寻找合约创建
    print("\n扫描最近的合约创建交易...")
    print("-" * 60)

    contracts_found = {}
    count = 0

    for block_num in range(latest, max(0, latest - 5000), -1):
        try:
            block_data = rpc_call('eth_getBlockByNumber', [hex(block_num), True])
            for tx in block_data['result']['transactions']:
                creates = tx.get('creates')
                if creates:
                    # 尝试获取合约代码
                    code = rpc_call('eth_getCode', [creates, 'latest'])
                    code_len = len(code['result']) if code.get('result') else 0

                    if code_len > 2:  # 有实际代码
                        contracts_found[creates] = {
                            'block': block_num,
                            'from': tx['from'],
                            'code_length': code_len
                        }
                        print(f"区块 {block_num}: {creates}")
                        count += 1

                        if count >= 30:
                            break
        except Exception as e:
            continue

        if count >= 30:
            break

    print(f"\n找到 {len(contracts_found)} 个合约")

    # 已知的重要合约
    KNOWN_CONTRACTS = {
        '0x2222E9644CD033AeD841434f149f787c32c3aB54': 'POWER Token',
        '0x6BF2CE82a99a5C90178C4Ec00c94D71063f6951e': 'xulPayment',
    }

    print("\n" + "=" * 60)
    print("已知合约:")
    print("=" * 60)
    for addr, name in KNOWN_CONTRACTS.items():
        # 查询余额
        balance = rpc_call('eth_getBalance', [addr, 'latest'])
        bal = int(balance['result'], 16) / 1e18
        print(f"\n{name}:")
        print(f"  地址: {addr}")
        print(f"  余额: {bal:.4f} XUL")

    return contracts_found

if __name__ == "__main__":
    main()
