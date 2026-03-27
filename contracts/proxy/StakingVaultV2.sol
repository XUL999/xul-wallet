// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/security/PausableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";

/**
 * @title StakingVaultV2
 * @dev XUL 质押合约 - 可升级版本
 * @notice 年化收益 25%，支持委托治理
 * 
 * 安全特性：
 * - UUPS 可升级模式
 * - ReentrancyGuard 防重入
 * - Pausable 紧急暂停
 * - 权限控制
 */
contract StakingVaultV2 is 
    Initializable,
    UUPSUpgradeable,
    OwnableUpgradeable,
    PausableUpgradeable,
    ReentrancyGuardUpgradeable 
{
    // ============ 版本控制 ============
    uint256 public constant VERSION = 2;
    
    // ============ 状态变量 ============
    address public governance;           // 治理合约地址
    address public xulToken;             // XUL 代币地址 (address(0) = 原生币)
    
    uint256 public totalStaked;          // 总质押量
    uint256 public totalRewardsPaid;     // 总支付奖励
    uint256 public annualYieldBps;       // 年化收益率 (基点, 2500 = 25%)
    uint256 public minStakeAmount;       // 最小质押量
    uint256 public unlockPeriod;         // 解锁周期 (秒)
    
    // ============ 用户质押信息 ============
    struct StakeInfo {
        uint256 amount;                  // 质押数量
        uint256 startTime;               // 开始时间
        uint256 lastClaimTime;           // 上次领取时间
        uint256 pendingReward;           // 待领取奖励
    }
    
    mapping(address => StakeInfo) public stakes;
    mapping(address => bool) public isStaking;
    address[] public stakerList;
    mapping(address => uint256) public stakerIndex;
    
    // ============ 事件 ============
    event Staked(address indexed user, uint256 amount, uint256 timestamp);
    event Unstaked(address indexed user, uint256 amount, uint256 reward, uint256 timestamp);
    event RewardClaimed(address indexed user, uint256 reward, uint256 timestamp);
    event EmergencyWithdraw(address indexed admin, uint256 amount);
    event ParametersUpdated(uint256 minStake, uint256 unlockPeriod, uint256 annualYield);
    event GovernanceUpdated(address indexed oldGov, address indexed newGov);
    
    // ============ 错误 ============
    error BelowMinimumStake();
    error NotStaking();
    error StillLocked();
    error NoReward();
    error TransferFailed();
    error ZeroAddress();
    error Unauthorized();
    
    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }
    
    /**
     * @dev 初始化函数 (替换构造函数)
     */
    function initialize(
        address _governance,
        uint256 _minStakeAmount,
        uint256 _unlockPeriod,
        uint256 _annualYieldBps
    ) public initializer {
        __UUPSUpgradeable_init();
        __Ownable_init(msg.sender);
        __Pausable_init();
        __ReentrancyGuard_init();
        
        governance = _governance;
        xulToken = address(0);
        minStakeAmount = _minStakeAmount;
        unlockPeriod = _unlockPeriod;
        annualYieldBps = _annualYieldBps;
        totalStaked = 0;
        totalRewardsPaid = 0;
    }
    
    // ============ 核心质押功能 ============
    
    /**
     * @dev 质押 XUL
     */
    function stake() external payable nonReentrant whenNotPaused {
        if (msg.value < minStakeAmount) revert BelowMinimumStake();
        
        address user = msg.sender;
        
        if (isStaking[user]) {
            // 复利：追加质押并重置时间
            uint256 reward = calculateReward(user);
            stakes[user].pendingReward += reward;
            stakes[user].amount += msg.value;
            stakes[user].startTime = block.timestamp;
            stakes[user].lastClaimTime = block.timestamp;
        } else {
            // 新质押
            stakes[user] = StakeInfo({
                amount: msg.value,
                startTime: block.timestamp,
                lastClaimTime: block.timestamp,
                pendingReward: 0
            });
            isStaking[user] = true;
            stakerIndex[user] = stakerList.length;
            stakerList.push(user);
        }
        
        totalStaked += msg.value;
        emit Staked(user, msg.value, block.timestamp);
    }
    
    /**
     * @dev 解除质押 (需要等待解锁期)
     */
    function unstake() external nonReentrant whenNotPaused {
        address user = msg.sender;
        if (!isStaking[user]) revert NotStaking();
        
        StakeInfo memory stakeInfo = stakes[user];
        if (block.timestamp < stakeInfo.startTime + unlockPeriod) revert StillLocked();
        
        uint256 reward = calculateReward(user);
        uint256 total = stakeInfo.amount + stakeInfo.pendingReward + reward;
        
        // 重置状态
        totalStaked -= stakeInfo.amount;
        delete stakes[user];
        isStaking[user] = false;
        
        // 从 stakerList 移除
        _removeStaker(user);
        
        // 转账
        (bool success, ) = payable(user).call{value: total}("");
        if (!success) revert TransferFailed();
        
        emit Unstaked(user, stakeInfo.amount, reward, block.timestamp);
    }
    
    /**
     * @dev 领取奖励 (不解除质押)
     */
    function claimReward() external nonReentrant whenNotPaused {
        address user = msg.sender;
        if (!isStaking[user]) revert NotStaking();
        
        uint256 reward = calculateReward(user) + stakes[user].pendingReward;
        if (reward == 0) revert NoReward();
        
        stakes[user].pendingReward = 0;
        stakes[user].lastClaimTime = block.timestamp;
        totalRewardsPaid += reward;
        
        (bool success, ) = payable(user).call{value: reward}("");
        if (!success) revert TransferFailed();
        
        emit RewardClaimed(user, reward, block.timestamp);
    }
    
    /**
     * @dev 计算用户当前奖励
     */
    function calculateReward(address user) public view returns (uint256) {
        if (!isStaking[user]) return 0;
        
        StakeInfo memory stakeInfo = stakes[user];
        uint256 stakingSeconds = block.timestamp - stakeInfo.lastClaimTime;
        uint256 yearlyReward = (stakeInfo.amount * annualYieldBps) / 10000;
        uint256 reward = (yearlyReward * stakingSeconds) / 365 days;
        
        return reward + stakeInfo.pendingReward;
    }
    
    // ============ 查询功能 ============
    
    function getStakeInfo(address user) external view returns (
        uint256 amount,
        uint256 startTime,
        uint256 pendingReward,
        uint256 currentReward,
        bool staking
    ) {
        StakeInfo memory info = stakes[user];
        return (
            info.amount,
            info.startTime,
            info.pendingReward,
            calculateReward(user),
            isStaking[user]
        );
    }
    
    function getStakerCount() external view returns (uint256) {
        return stakerList.length;
    }
    
    // ============ 管理功能 (Owner 或 Governance) ============
    
    modifier onlyGovernanceOrOwner() {
        if (msg.sender != owner() && msg.sender != governance) revert Unauthorized();
        _;
    }
    
    function updateParameters(
        uint256 _minStakeAmount,
        uint256 _unlockPeriod,
        uint256 _annualYieldBps
    ) external onlyGovernanceOrOwner {
        minStakeAmount = _minStakeAmount;
        unlockPeriod = _unlockPeriod;
        annualYieldBps = _annualYieldBps;
        emit ParametersUpdated(_minStakeAmount, _unlockPeriod, _annualYieldBps);
    }
    
    function setGovernance(address _governance) external onlyOwner {
        if (_governance == address(0)) revert ZeroAddress();
        address oldGov = governance;
        governance = _governance;
        emit GovernanceUpdated(oldGov, _governance);
    }
    
    /**
     * @dev 紧急暂停
     */
    function pause() external onlyOwner {
        _pause();
    }
    
    function unpause() external onlyOwner {
        _unpause();
    }
    
    /**
     * @dev 紧急提款 (仅 owner，用于应对极端情况)
     */
    function emergencyWithdraw(uint256 amount) external onlyOwner {
        require(address(this).balance >= amount, "Insufficient balance");
        totalStaked = 0; // 标记紧急状态
        (bool success, ) = payable(owner()).call{value: amount}("");
        if (!success) revert TransferFailed();
        emit EmergencyWithdraw(owner(), amount);
    }
    
    // ============ 内部函数 ============
    
    function _removeStaker(address user) internal {
        uint256 index = stakerIndex[user];
        if (index >= stakerList.length) return;
        
        if (index < stakerList.length - 1) {
            address lastStaker = stakerList[stakerList.length - 1];
            stakerList[index] = lastStaker;
            stakerIndex[lastStaker] = index;
        }
        stakerList.pop();
        delete stakerIndex[user];
    }
    
    // ============ UUPS 升级授权 ============
    
    function _authorizeUpgrade(address newImplementation) internal override onlyOwner {}
    
    // ============ 接收 ETH ============
    
    receive() external payable {
        // 允许直接转账质押
    }
}
