#!/usr/bin/env python3
import json
import urllib.request

rpc_url = 'https://pro.rswl.ai'

# 查询最新区块和网络状态
def rpc_call(method, params=[]):
    payload = json.dumps({
        'jsonrpc': '2.0',
        'method': method,
        'params': params,
        'id': 1
    }).encode()
    req = urllib.request.Request(
        rpc_url,
        data=payload,
        headers={'Content-Type': 'application/json'}
    )
    with urllib.request.urlopen(req, timeout=10) as r:
        return json.loads(r.read())

try:
    # 检查连接
    block = rpc_call('eth_blockNumber')
    print('Latest block:', int(block['result'], 16))

    # 检查 gas price
    gas_price = rpc_call('eth_gasPrice')
    gwei = int(gas_price['result'], 16) / 1e9
    print('Gas price:', gwei, 'Gwei')

    # 检查余额
    balance = rpc_call('eth_getBalance', ['0xC2F803f72033210718dbF150301b5A88Bb2C12CC', 'latest'])
    xul = int(balance['result'], 16) / 1e18
    print('Balance:', xul, 'XUL')

    # 估算部署 gas
    # 简单合约大约需要 300000 gas
    gas_needed = 300000
    gas_cost = gas_needed * int(gas_price['result'], 16) / 1e18
    print('Estimated deploy cost:', gas_cost, 'XUL')
    print('Sufficient balance:', xul > gas_cost)

    # 检查 chain id
    chain = rpc_call('eth_chainId')
    print('Chain ID:', int(chain['result'], 16))

except Exception as e:
    print('Error:', e)
