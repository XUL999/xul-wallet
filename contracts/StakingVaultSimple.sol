// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

contract StakingVaultSimple {
    address public admin;
    address public governance;
    uint256 public totalStaked;
    uint256 public annualYieldBps = 2500;
    uint256 public minStakeAmount = 100 * 10**18;
    uint256 public unlockPeriod = 14 days;
    
    struct StakeInfo {
        uint256 amount;
        uint256 startTime;
        uint256 lastClaimTime;
        uint256 pendingReward;
    }
    
    mapping(address => StakeInfo) public stakes;
    mapping(address => bool) public isStaking;
    
    event Staked(address indexed user, uint256 amount);
    event Unstaked(address indexed user, uint256 amount, uint256 reward);
    event RewardClaimed(address indexed user, uint256 reward);
    
    error BelowMinimum();
    error NotStaking();
    error StillLocked();
    error NoReward();
    error TransferFailed();
    error Unauthorized();
    
    constructor() {
        admin = msg.sender;
    }
    
    function stake() external payable {
        if (msg.value < minStakeAmount) revert BelowMinimum();
        
        address user = msg.sender;
        
        if (isStaking[user]) {
            stakes[user].pendingReward += _calculateReward(user);
            stakes[user].amount += msg.value;
            stakes[user].startTime = block.timestamp;
            stakes[user].lastClaimTime = block.timestamp;
        } else {
            stakes[user] = StakeInfo({
                amount: msg.value,
                startTime: block.timestamp,
                lastClaimTime: block.timestamp,
                pendingReward: 0
            });
            isStaking[user] = true;
        }
        
        totalStaked += msg.value;
        emit Staked(user, msg.value);
    }
    
    function unstake() external {
        if (!isStaking[msg.sender]) revert NotStaking();
        
        StakeInfo memory info = stakes[msg.sender];
        if (block.timestamp < info.startTime + unlockPeriod) revert StillLocked();
        
        uint256 reward = _calculateReward(msg.sender) + info.pendingReward;
        uint256 total = info.amount + reward;
        
        totalStaked -= info.amount;
        delete stakes[msg.sender];
        delete isStaking[msg.sender];
        
        (bool s, ) = payable(msg.sender).call{value: total}("");
        if (!s) revert TransferFailed();
        
        emit Unstaked(msg.sender, info.amount, reward);
    }
    
    function claimReward() external {
        if (!isStaking[msg.sender]) revert NotStaking();
        
        uint256 reward = _calculateReward(msg.sender) + stakes[msg.sender].pendingReward;
        if (reward == 0) revert NoReward();
        
        stakes[msg.sender].pendingReward = 0;
        stakes[msg.sender].lastClaimTime = block.timestamp;
        
        (bool s, ) = payable(msg.sender).call{value: reward}("");
        if (!s) revert TransferFailed();
        
        emit RewardClaimed(msg.sender, reward);
    }
    
    function _calculateReward(address user) internal view returns (uint256) {
        if (!isStaking[user]) return 0;
        uint256 secs = block.timestamp - stakes[user].lastClaimTime;
        return (stakes[user].amount * annualYieldBps * secs) / (10000 * 365 days);
    }
    
    // 供 Governance 调用的查询函数
    function getStakeAmount(address user) external view returns (uint256) {
        return stakes[user].amount;
    }
    
    function getStakeInfo(address user) external view returns (
        uint256 amount,
        uint256 startTime,
        uint256 pendingReward,
        uint256 currentReward,
        bool staking
    ) {
        StakeInfo memory i = stakes[user];
        return (
            i.amount,
            i.startTime,
            i.pendingReward,
            _calculateReward(user),
            isStaking[user]
        );
    }
    
    function updateParameters(uint256 _min, uint256 _unlock, uint256 _yield) external {
        if (msg.sender != admin && msg.sender != governance) revert Unauthorized();
        minStakeAmount = _min;
        unlockPeriod = _unlock;
        annualYieldBps = _yield;
    }
    
    function setGovernance(address _g) external {
        if (msg.sender != admin) revert Unauthorized();
        governance = _g;
    }
    
    function transferAdmin(address a) external {
        if (msg.sender != admin) revert Unauthorized();
        admin = a;
    }
    
    receive() external payable {}
}
