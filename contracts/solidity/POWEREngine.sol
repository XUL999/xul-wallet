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
    function mintPOWER(uint256 _xulAmount) external returns (uint256 powerAmount) {
        require(_xulAmount >= 1 * 10**18, "Amount too small"); // 最少 1 XUL
        
        // 计算 POWER 数量
        powerAmount = (_xulAmount * mintRate) / 1;
        
        // 销毁 XUL（发送到销毁地址）
        (bool success, ) = payable(burnAddress).call{value: _xulAmount}("");
        require(success, "XUL transfer failed");
        
        // 铸造 POWER
        IPowerToken(powerToken).mint(msg.sender, powerAmount);
        
        emit POWERMinted(msg.sender, _xulAmount, powerAmount);
    }
    
    /**
     * @notice 销毁 POWER
     * @param _amount 销毁数量
     */
    function burn(uint256 _amount) external {
        uint256 fee = (_amount * burnShare) / 10000;
        uint256 burnAmount = _amount - fee;
        
        // 销毁 POWER
        IPowerToken(powerToken).burn(msg.sender, _amount);
        
        // 费用
        if (fee > 0) {
            IPowerToken(powerToken).transfer(feeRecipient, fee);
        }
        
        emit POWERBurned(msg.sender, _amount, fee);
    }
    
    /**
     * @notice 支付服务费用
     * @param _provider 服务提供商
     * @param _powerAmount 支付数量
     * @param _serviceId 服务 ID
     */
    function payForService(
        address _provider,
        uint256 _powerAmount,
        bytes32 _serviceId
    ) external {
        require(_provider != address(0), "Invalid provider");
        
        uint256 fee = (_powerAmount * burnShare) / 10000;
        uint256 payment = _powerAmount - fee;
        
        // 转移 POWER
        IPowerToken(powerToken).transferFrom(msg.sender, _provider, payment);
        
        // 销毁费用
        if (fee > 0) {
            IPowerToken(powerToken).burn(msg.sender, fee);
        }
        
        emit ServicePaid(msg.sender, _provider, _powerAmount, _serviceId);
    }
    
    // ============ 管理功能 ============
    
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
     * @notice 设置 POWER 代币地址
     */
    function setPowerToken(address _token) external {
        require(msg.sender == admin, "Not admin");
        powerToken = _token;
    }
    
    /**
     * @notice 设置治理合约
     */
    function setGovernance(address _governance) external {
        require(msg.sender == admin, "Not admin");
        governance = _governance;
    }
}

// ============ 接口 ============

interface IPowerToken {
    function mint(address to, uint256 amount) external;
    function burn(address from, uint256 amount) external;
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}
