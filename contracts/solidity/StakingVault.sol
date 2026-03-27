// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

/**
 * @title StakingVault
 * @dev XUL 质押合约 - Phase 2
 * 支持质押、解除质押、奖励领取、委托质押
 */
contract StakingVault {
    
    // ============ 状态变量 ============
    
    /// @notice XUL 代币地址
    address public xulToken;
    
    /// @notice 治理合约地址
    address public governance;
    
    /// @notice 管理员地址
    address public admin;
    
    /// @notice 最低质押数量
    uint256 public minStakeAmount;
    
    /// @notice 解锁期（秒）
    uint256 public unbondingPeriod;
    
    /// @notice 年化收益率 (e.g., 2500 = 25%)
    uint256 public apy;
    
    /// @notice 总质押量
    uint256 public totalStaked;
    
    /// @notice 质押信息
    mapping(uint256 => StakeInfo) public stakes;
    uint256 public stakeCount;
    
    /// @notice 用户质押列表
    mapping(address => uint256[]) public userStakes;
    
    // ============ 数据结构 ============
    
    struct StakeInfo {
        address owner;           // 质押者
        uint256 amount;         // 质押数量
        uint256 startTime;      // 开始时间
        uint256 lockPeriod;     // 锁定期（秒）
        uint256 unlockTime;     // 解锁时间
        uint256 claimedReward;   // 已领取奖励
        bool claimed;            // 是否已领取本金
    }
    
    // ============ 事件 ============
    
    event Staked(
        address indexed user,
        uint256 indexed stakeId,
        uint256 amount,
        uint256 unlockTime
    );
    
    event Unstaked(
        address indexed user,
        uint256 indexed stakeId,
        uint256 amount
    );
    
    event RewardPaid(
        address indexed user,
        uint256 indexed stakeId,
        uint256 reward
    );
    
    event APYUpdated(uint256 newAPY);
    
    event MinStakeAmountUpdated(uint256 newMinAmount);
    
    // ============ 构造函数 ============
    
    constructor(
        address _admin,
        uint256 _unbondingPeriod
    ) {
        admin = _admin;
        unbondingPeriod = _unbondingPeriod;
        minStakeAmount = 100 * 10**18; // 默认 100 XUL
        apy = 2500; // 默认 25%
    }
    
    // ============ 质押功能 ============
    
    /**
     * @notice 质押 XUL
     * @param _amount 质押数量
     * @param _lockPeriod 锁定期（秒）
     */
    function stake(uint256 _amount, uint256 _lockPeriod) external {
        require(_amount >= minStakeAmount, "Amount below minimum");
        require(_lockPeriod >= unbondingPeriod, "Lock period too short");
        
        // 转移 XUL
        IERC20(xulToken).transferFrom(msg.sender, address(this), _amount);
        
        uint256 unlockTime = block.timestamp + _lockPeriod;
        
        // 创建质押记录
        stakes[stakeCount] = StakeInfo({
            owner: msg.sender,
            amount: _amount,
            startTime: block.timestamp,
            lockPeriod: _lockPeriod,
            unlockTime: unlockTime,
            claimedReward: 0,
            claimed: false
        });
        
        userStakes[msg.sender].push(stakeCount);
        stakeCount++;
        totalStaked += _amount;
        
        emit Staked(msg.sender, stakeCount - 1, _amount, unlockTime);
    }
    
    /**
     * @notice 解除质押
     * @param _stakeId 质押 ID
     */
    function unstake(uint256 _stakeId) external {
        require(_stakeId < stakeCount, "Invalid stake ID");
        StakeInfo storage stakeInfo = stakes[_stakeId];
        require(stakeInfo.owner == msg.sender, "Not owner");
        require(block.timestamp >= stakeInfo.unlockTime, "Not yet unlocked");
        require(!stakeInfo.claimed, "Already claimed");
        
        // 计算并领取奖励
        uint256 reward = getPendingReward(_stakeId);
        uint256 total = stakeInfo.amount + reward;
        
        stakeInfo.claimed = true;
        totalStaked -= stakeInfo.amount;
        
        // 转移代币
        IERC20(xulToken).transfer(msg.sender, total);
        
        emit Unstaked(msg.sender, _stakeId, stakeInfo.amount);
        if (reward > 0) {
            emit RewardPaid(msg.sender, _stakeId, reward);
        }
    }
    
    /**
     * @notice 领取奖励（不解除质押）
     * @param _stakeId 质押 ID
     */
    function claimReward(uint256 _stakeId) external {
        require(_stakeId < stakeCount, "Invalid stake ID");
        StakeInfo storage stakeInfo = stakes[_stakeId];
        require(stakeInfo.owner == msg.sender, "Not owner");
        require(!stakeInfo.claimed, "Stake fully claimed");
        
        uint256 reward = getPendingReward(_stakeId);
        require(reward > 0, "No reward");
        
        stakeInfo.claimedReward += reward;
        
        IERC20(xulToken).transfer(msg.sender, reward);
        
        emit RewardPaid(msg.sender, _stakeId, reward);
    }
    
    /**
     * @notice 获取待领取奖励
     */
    function getPendingReward(uint256 _stakeId) public view returns (uint256) {
        StakeInfo memory stakeInfo = stakes[_stakeId];
        if (stakeInfo.claimed) return 0;
        
        uint256 timeStaked = block.timestamp - stakeInfo.startTime;
        uint256 yearlyReward = (stakeInfo.amount * apy) / 10000;
        uint256 actualReward = (yearlyReward * timeStaked) / 365 days;
        
        return actualReward - stakeInfo.claimedReward;
    }
    
    /**
     * @notice 获取质押信息
     */
    function getStakeInfo(uint256 _stakeId) external view returns (
        address owner,
        uint256 amount,
        uint256 unlockTime,
        uint256 pendingReward,
        bool claimed
    ) {
        StakeInfo memory stakeInfo = stakes[_stakeId];
        return (
            stakeInfo.owner,
            stakeInfo.amount,
            stakeInfo.unlockTime,
            getPendingReward(_stakeId),
            stakeInfo.claimed
        );
    }
    
    /**
     * @notice 获取用户所有质押
     */
    function getUserStakes(address _user) external view returns (uint256[] memory) {
        return userStakes[_user];
    }
    
    // ============ 管理函数 ============
    
    function setXULToken(address _token) external {
        require(msg.sender == admin, "Not admin");
        xulToken = _token;
    }
    
    function setGovernance(address _governance) external {
        require(msg.sender == admin, "Not admin");
        governance = _governance;
    }
    
    function setMinStakeAmount(uint256 _amount) external {
        require(msg.sender == admin || msg.sender == governance, "Not authorized");
        minStakeAmount = _amount;
        emit MinStakeAmountUpdated(_amount);
    }
    
    function setAPY(uint256 _apy) external {
        require(msg.sender == admin || msg.sender == governance, "Not authorized");
        apy = _apy;
        emit APYUpdated(_apy);
    }
}

// ============ 接口 ============

interface IERC20 {
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
}
