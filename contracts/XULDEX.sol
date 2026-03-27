// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title XULDEX - Simple DEX Router
/// @notice Decentralized exchange router for XUL Chain

contract XULDEX {
    address public factory;
    address public xulToken; // Native coin address
    
    mapping(address => uint256) public balances;
    
    struct Pool {
        address tokenA;
        address tokenB;
        uint256 reserveA;
        uint256 reserveB;
        uint256 lastUpdate;
    }
    
    mapping(bytes32 => Pool) public pools;
    
    event LiquidityAdded(address indexed provider, uint256 amountA, uint256 amountB);
    event LiquidityRemoved(address indexed provider, uint256 amountA, uint256 amountB);
    event Swap(address indexed user, address tokenIn, address tokenOut, uint256 amountIn, uint256 amountOut);
    
    constructor(address _factory) {
        factory = _factory;
        xulToken = address(0); // Native coin
    }
    
    /// @notice Add liquidity to pool
    /// @param _tokenB Token B address (address(0) for XUL)
    /// @return poolId Pool identifier
    function addLiquidity(address _tokenB) external payable returns (bytes32 poolId) {
        require(msg.value > 0, "No XUL provided");
        
        poolId = keccak256(abi.encodePacked(xulToken, _tokenB));
        Pool storage pool = pools[poolId];
        
        uint256 amountB = msg.value; // Simplified
        
        if (pool.reserveA == 0 && pool.reserveB == 0) {
            pool.tokenA = xulToken;
            pool.tokenB = _tokenB;
            pool.reserveA = msg.value;
            pool.reserveB = amountB;
        } else {
            pool.reserveA += msg.value;
            pool.reserveB += amountB;
        }
        
        pool.lastUpdate = block.timestamp;
        balances[msg.sender] += msg.value;
        
        emit LiquidityAdded(msg.sender, msg.value, amountB);
    }
    
    /// @notice Swap XUL for token
    /// @param _tokenOut Output token address
    /// @param _minOut Minimum output amount
    function swapXULForToken(address _tokenOut, uint256 _minOut) external payable {
        require(msg.value > 0, "No XUL sent");
        
        bytes32 poolId = keccak256(abi.encodePacked(xulToken, _tokenOut));
        Pool storage pool = pools[poolId];
        
        require(pool.reserveA > 0 && pool.reserveB > 0, "Pool not exist");
        
        // Simple swap calculation (for demo)
        uint256 amountOut = msg.value * pool.reserveB / pool.reserveA;
        require(amountOut >= _minOut, "Slippage");
        
        pool.reserveA += msg.value;
        pool.reserveB -= amountOut;
        
        // Transfer output token (simplified - would need actual token transfer)
        emit Swap(msg.sender, xulToken, _tokenOut, msg.value, amountOut);
    }
    
    /// @notice Get pool info
    /// @param _poolId Pool identifier
    /// @return (reserveA, reserveB)
    function getPoolReserves(bytes32 _poolId) external view returns (uint256, uint256) {
        Pool storage pool = pools[_poolId];
        return (pool.reserveA, pool.reserveB);
    }
    
    /// @notice Get swap output amount
    /// @param _amountIn Input amount
    /// @param _reserveIn Input reserve
    /// @param _reserveOut Output reserve
    /// @return uint256 Output amount
    function getAmountOut(uint256 _amountIn, uint256 _reserveIn, uint256 _reserveOut) public pure returns (uint256) {
        require(_amountIn > 0, "Amount in is 0");
        require(_reserveIn > 0 && _reserveOut > 0, "Invalid reserves");
        
        uint256 amountInWithFee = _amountIn * 997;
        uint256 numerator = amountInWithFee * _reserveOut;
        uint256 denominator = _reserveIn * 1000 + amountInWithFee;
        
        return numerator / denominator;
    }
}
