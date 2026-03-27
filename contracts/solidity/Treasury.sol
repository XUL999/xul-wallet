// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

/**
 * @title Treasury
 * @dev XUL 社区金库合约 - Phase 3
 */
contract Treasury {
    
    // ============ 状态变量 ============
    
    /// @notice 管理员
    address public admin;
    
    /// @notice 治理合约
    address public governance;
    
    /// @notice Grant 数量
    uint256 public grantCount;
    
    /// @notice Grant 信息
    mapping(uint256 => Grant) public grants;
    
    /// @notice 是否已领取
    mapping(uint256 => bool) public claimed;
    
    // ============ 数据结构 ============
    
    struct Grant {
        address recipient;   // 接收者
        uint256 amount;      // 金额
        address token;       // 代币地址（0 = XUL）
        string description;  // 描述
        uint256 createdAt; // 创建时间
    }
    
    // ============ 事件 ============
    
    event GrantApproved(
        uint256 indexed grantId,
        address indexed recipient,
        uint256 amount,
        string description
    );
    
    event GrantClaimed(
        uint256 indexed grantId,
        address indexed recipient,
        uint256 amount
    );
    
    // ============ 构造函数 ============
    
    constructor(address _admin) {
        admin = _admin;
    }
    
    // ============ 核心功能 ============
    
    /**
     * @notice 批准 Grant（仅管理员或治理）
     */
    function approveGrant(
        address _recipient,
        uint256 _amount,
        address _token,
        string memory _description
    ) external returns (uint256) {
        require(msg.sender == admin || msg.sender == governance, "Not authorized");
        require(_recipient != address(0), "Invalid recipient");
        require(_amount > 0, "Invalid amount");
        
        uint256 grantId = grantCount++;
        
        grants[grantId] = Grant({
            recipient: _recipient,
            amount: _amount,
            token: _token,
            description: _description,
            createdAt: block.timestamp
        });
        
        emit GrantApproved(grantId, _recipient, _amount, _description);
        
        return grantId;
    }
    
    /**
     * @notice 领取 Grant
     */
    function claimGrant(uint256 _grantId) external {
        require(_grantId < grantCount, "Invalid grant");
        require(!claimed[_grantId], "Already claimed");
        
        Grant storage grant = grants[_grantId];
        require(msg.sender == grant.recipient, "Not recipient");
        
        claimed[_grantId] = true;
        
        if (grant.token == address(0)) {
            // XUL
            (bool success, ) = payable(msg.sender).call{value: grant.amount}("");
            require(success, "Transfer failed");
        } else {
            // ERC-20
            IERC20(grant.token).transfer(msg.sender, grant.amount);
        }
        
        emit GrantClaimed(_grantId, msg.sender, grant.amount);
    }
    
    // ============ 查询功能 ============
    
    /**
     * @notice 获取 Grant 信息
     */
    function getGrantInfo(uint256 _grantId) external view returns (
        address recipient,
        uint256 amount,
        address token,
        string memory description,
        uint256 createdAt,
        bool isClaimed
    ) {
        Grant memory grant = grants[_grantId];
        return (
            grant.recipient,
            grant.amount,
            grant.token,
            grant.description,
            grant.createdAt,
            claimed[_grantId]
        );
    }
    
    /**
     * @notice 获取合约余额
     */
    function getBalance() external view returns (uint256 xulBalance, uint256[] memory tokenBalances) {
        xulBalance = address(this).balance;
        // 可扩展支持多代币
    }
    
    // ============ 管理功能 ============
    
    function setAdmin(address _admin) external {
        require(msg.sender == admin, "Not admin");
        admin = _admin;
    }
    
    function setGovernance(address _governance) external {
        require(msg.sender == admin, "Not admin");
        governance = _governance;
    }
    
    /**
     * @notice 提取资金（紧急）
     */
    function emergencyWithdraw(address _token, uint256 _amount) external {
        require(msg.sender == admin, "Not admin");
        
        if (_token == address(0)) {
            (bool success, ) = payable(admin).call{value: _amount}("");
            require(success, "Transfer failed");
        } else {
            IERC20(_token).transfer(admin, _amount);
        }
    }
}

// ============ 接口 ============

interface IERC20 {
    function transfer(address to, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
}
