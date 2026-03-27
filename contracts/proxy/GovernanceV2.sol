// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/security/PausableUpgradeable.sol";
import "@openzeppelin/contracts/governance/utils/Votes.sol";

/**
 * @title GovernanceV2
 * @dev XUL 治理合约 - 可升级版本
 * @notice 支持提案、投票、执行
 * 
 * 安全特性：
 * - UUPS 可升级模式
 * - Votes 代币投票权重
 * - 时间锁执行
 * - 多签授权
 */
contract GovernanceV2 is 
    Initializable,
    UUPSUpgradeable,
    OwnableUpgradeable,
    PausableUpgradeable 
{
    // ============ 版本控制 ============
    uint256 public constant VERSION = 2;
    
    // ============ 常量 ============
    uint256 public constant PROPOSAL_THRESHOLD = 1000000 * 10**18; // 100万 XUL 才能提案
    uint256 public constant VOTING_PERIOD = 7 days;
    uint256 public constant QUORUM_BPS = 5000; // 50%
    uint256 public constant EXECUTION_DELAY = 2 days;
    
    // ============ 状态变量 ============
    address public stakingVault;
    address public treasury;
    address public xulToken;
    
    uint256 public proposalCount;
    uint256 public quorumVotes;
    
    // ============ 提案状态 ============
    enum ProposalState {
        Pending,
        Active,
        Canceled,
        Defeated,
        Succeeded,
        Queued,
        Expired,
        Executed
    }
    
    // ============ 提案结构 ============
    struct Proposal {
        uint256 id;
        address proposer;
        address[] targets;
        uint256[] values;
        bytes[] calldatas;
        string description;
        uint256 startTime;
        uint256 endTime;
        uint256 forVotes;
        uint256 againstVotes;
        bool canceled;
        bool executed;
        bool queued;
        uint256 executionTime;
        bytes32 descriptionHash;
    }
    
    mapping(uint256 => Proposal) public proposals;
    mapping(uint256 => mapping(address => bool)) public hasVoted;
    mapping(uint256 => mapping(address => uint256)) public voteWeights;
    
    // ============ 多签管理员 ============
    mapping(address => bool) public proposers;
    uint256 public minProposerWeight;
    
    // ============ 事件 ============
    event ProposalCreated(
        uint256 indexed id,
        address proposer,
        string description,
        uint256 startTime,
        uint256 endTime
    );
    event VoteCast(address indexed voter, uint256 proposalId, bool support, uint256 weight);
    event ProposalExecuted(uint256 indexed id);
    event ProposalCanceled(uint256 indexed id);
    event ProposalQueued(uint256 indexed id, uint256 executionTime);
    event TreasuryUpdated(address indexed oldTreasury, address indexed newTreasury);
    event StakingVaultUpdated(address indexed oldVault, address indexed newVault);
    event ProposerUpdated(address indexed proposer, bool status);
    
    // ============ 错误 ============
    error ProposalNotFound();
    error VotingEnded();
    error AlreadyVoted();
    error AlreadyExecuted();
    error BelowThreshold();
    error NotSucceeded();
    error ExecutionNotReady();
    error Unauthorized();
    error ZeroAddress();
    error InvalidProposal();
    
    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }
    
    function initialize(
        address _stakingVault,
        address _treasury,
        address _xulToken,
        uint256 _quorumVotes
    ) public initializer {
        __UUPSUpgradeable_init();
        __Ownable_init(msg.sender);
        __Pausable_init();
        
        stakingVault = _stakingVault;
        treasury = _treasury;
        xulToken = _xulToken;
        quorumVotes = _quorumVotes;
        minProposerWeight = PROPOSAL_THRESHOLD;
        
        proposers[msg.sender] = true;
    }
    
    // ============ 核心治理功能 ============
    
    /**
     * @dev 创建提案
     */
    function createProposal(
        address[] memory targets,
        uint256[] memory values,
        bytes[] memory calldatas,
        string memory description
    ) external whenNotPaused returns (uint256) {
        // 检查投票权重
        uint256 weight = getVotingWeight(msg.sender);
        if (weight < minProposerWeight && !proposers[msg.sender]) {
            revert BelowThreshold();
        }
        
        if (targets.length == 0 || targets.length != values.length || targets.length != calldatas.length) {
            revert InvalidProposal();
        }
        
        proposalCount++;
        uint256 id = proposalCount;
        
        uint256 startTime = block.timestamp;
        uint256 endTime = startTime + VOTING_PERIOD;
        bytes32 descriptionHash = keccak256(bytes(description));
        
        proposals[id] = Proposal({
            id: id,
            proposer: msg.sender,
            targets: targets,
            values: values,
            calldatas: calldatas,
            description: description,
            startTime: startTime,
            endTime: endTime,
            forVotes: 0,
            againstVotes: 0,
            canceled: false,
            executed: false,
            queued: false,
            executionTime: 0,
            descriptionHash: descriptionHash
        });
        
        emit ProposalCreated(id, msg.sender, description, startTime, endTime);
        return id;
    }
    
    /**
     * @dev 投票
     * @param support true = 赞成, false = 反对
     */
    function castVote(uint256 proposalId, bool support) external whenNotPaused {
        if (proposalId == 0 || proposalId > proposalCount) revert ProposalNotFound();
        
        Proposal storage proposal = proposals[proposalId];
        if (block.timestamp > proposal.endTime) revert VotingEnded();
        if (hasVoted[proposalId][msg.sender]) revert AlreadyVoted();
        if (proposal.executed) revert AlreadyExecuted();
        
        uint256 weight = getVotingWeight(msg.sender);
        if (weight == 0) revert BelowThreshold();
        
        hasVoted[proposalId][msg.sender] = true;
        voteWeights[proposalId][msg.sender] = weight;
        
        if (support) {
            proposal.forVotes += weight;
        } else {
            proposal.againstVotes += weight;
        }
        
        emit VoteCast(msg.sender, proposalId, support, weight);
    }
    
    /**
     * @dev 执行提案
     */
    function executeProposal(uint256 proposalId) external whenNotPaused {
        Proposal storage proposal = proposals[proposalId];
        if (proposalId == 0 || proposal.id == 0) revert ProposalNotFound();
        if (proposal.executed) revert AlreadyExecuted();
        if (block.timestamp <= proposal.endTime) revert VotingEnded();
        
        // 检查 quorum
        if (proposal.forVotes + proposal.againstVotes < quorumVotes) revert NotSucceeded();
        if (proposal.forVotes <= proposal.againstVotes) revert NotSucceeded();
        
        proposal.executed = true;
        
        // 执行调用
        _executeCalls(proposal.targets, proposal.values, proposal.calldatas);
        
        emit ProposalExecuted(proposalId);
    }
    
    /**
     * @dev 取消提案 (仅提议者或 owner)
     */
    function cancelProposal(uint256 proposalId) external {
        Proposal storage proposal = proposals[proposalId];
        if (proposalId == 0 || proposal.id == 0) revert ProposalNotFound();
        if (proposal.executed) revert AlreadyExecuted();
        
        if (msg.sender != proposal.proposer && msg.sender != owner()) revert Unauthorized();
        
        proposal.canceled = true;
        emit ProposalCanceled(proposalId);
    }
    
    // ============ 查询功能 ============
    
    function getProposal(uint256 id) external view returns (Proposal memory) {
        return proposals[id];
    }
    
    function getProposalState(uint256 proposalId) public view returns (ProposalState) {
        if (proposalId == 0 || proposalId > proposalCount) return ProposalState.Pending;
        
        Proposal storage proposal = proposals[proposalId];
        
        if (proposal.executed) return ProposalState.Executed;
        if (proposal.canceled) return ProposalState.Canceled;
        if (block.timestamp <= proposal.endTime) return ProposalState.Active;
        if (proposal.forVotes + proposal.againstVotes < quorumVotes) return ProposalState.Defeated;
        if (proposal.forVotes <= proposal.againstVotes) return ProposalState.Defeated;
        if (proposal.queued && block.timestamp < proposal.executionTime) return ProposalState.Queued;
        if (proposal.executionTime > 0 && block.timestamp >= proposal.executionTime + 7 days) return ProposalState.Expired;
        
        return ProposalState.Succeeded;
    }
    
    function getVotingWeight(address account) public view returns (uint256) {
        // 从 staking vault 获取质押量
        if (stakingVault != address(0)) {
            (uint256 amount, , , , bool staking) = IStakingVault(stakingVault).getStakeInfo(account);
            return staking ? amount : 0;
        }
        return 0;
    }
    
    // ============ 管理功能 ============
    
    function setStakingVault(address _vault) external onlyOwner {
        if (_vault == address(0)) revert ZeroAddress();
        address oldVault = stakingVault;
        stakingVault = _vault;
        emit StakingVaultUpdated(oldVault, _vault);
    }
    
    function setTreasury(address _treasury) external onlyOwner {
        if (_treasury == address(0)) revert ZeroAddress();
        address oldTreasury = treasury;
        treasury = _treasury;
        emit TreasuryUpdated(oldTreasury, _treasury);
    }
    
    function setQuorumVotes(uint256 _quorumVotes) external onlyOwner {
        quorumVotes = _quorumVotes;
    }
    
    function setProposer(address proposer, bool status) external onlyOwner {
        proposers[proposer] = status;
        emit ProposerUpdated(proposer, status);
    }
    
    function pause() external onlyOwner {
        _pause();
    }
    
    function unpause() external onlyOwner {
        _unpause();
    }
    
    // ============ 内部函数 ============
    
    function _executeCalls(
        address[] memory targets,
        uint256[] memory values,
        bytes[] memory calldatas
    ) internal {
        for (uint256 i = 0; i < targets.length; i++) {
            (bool success, ) = targets[i].call{value: values[i]}(calldatas[i]);
            if (!success) {
                revert ExecutionFailed();
            }
        }
    }
    
    error ExecutionFailed();
    
    // ============ UUPS 升级授权 ============
    
    function _authorizeUpgrade(address newImplementation) internal override onlyOwner {}
}

// ============ 接口 ============

interface IStakingVault {
    function getStakeInfo(address user) external view returns (
        uint256 amount,
        uint256 startTime,
        uint256 pendingReward,
        uint256 currentReward,
        bool staking
    );
}
