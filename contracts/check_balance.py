#!/usr/bin/env python3
import json
import urllib.request

# XUL Chain RPC
rpc_url = 'https://pro.rswl.ai'

# 部署者地址
address = '0xC2F803f72033210718dbF150301b5A88Bb2C12CC'

# 查询余额
payload = json.dumps({
    'jsonrpc': '2.0',
    'method': 'eth_getBalance',
    'params': [address, 'latest'],
    'id': 1
}).encode()

req = urllib.request.Request(
    rpc_url,
    data=payload,
    headers={'Content-Type': 'application/json'}
)

try:
    with urllib.request.urlopen(req, timeout=10) as response:
        result = json.loads(response.read())
        if 'result' in result:
            balance_wei = int(result['result'], 16)
            balance_xul = balance_wei / 10**18
            print(f'钱包地址: {address}')
            print(f'余额: {balance_xul:.4f} XUL')
            print(f'余额 (wei): {balance_wei}')
        else:
            print('查询失败:', result)
except Exception as e:
    print(f'错误: {e}')
