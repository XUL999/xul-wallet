// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

/**
 * @title Governance
 * @dev XUL 链上治理合约 - Phase 2
 */
contract Governance {
    
    // ============ 状态变量 ============
    
    /// @notice 提案数量
    uint256 public proposalCount;
    
    /// @notice 提案信息
    mapping(uint256 => Proposal) public proposals;
    
    /// @notice 用户投票记录
    mapping(uint256 => mapping(address => Vote)) public votes;
    
    /// @notice 用户委托
    mapping(address => address) public delegates;
    
    /// @notice 用户投票权重
    mapping(address => uint256) public votingPower;
    
    /// @notice 管理员
    address public admin;
    
    /// @notice StakingVault 地址
    address public stakingVault;
    
    /// @notice 提案阈值
    uint256 public proposalThreshold;
    
    /// @notice 投票期（秒）
    uint256 public votingPeriod;
    
    /// @notice 时间锁（秒）
    uint256 public timelock;
    
    // ============ 数据结构 ============
    
    enum ProposalState { 
        Pending, 
        Active, 
        Defeated, 
        Succeeded, 
        Queued, 
        Executed, 
        Canceled 
    }
    
    struct Proposal {
        address proposer;              // 提案者
        address target;              // 目标合约
        bytes callData;              // 调用数据
        string description;          // 描述
        uint256 forVotes;             // 赞成票
        uint256 againstVotes;        // 反对票
        uint256 startTime;           // 开始时间
        uint256 endTime;             // 结束时间
        uint256 quorum;              // 法定人数
        ProposalState state;         // 状态
        bool executed;              // 是否已执行
        bool canceled;               // 是否已取消
    }
    
    struct Vote {
        bool support;               // 是否赞成
        uint256 weight;               // 投票权重
        bool voted;                  // 是否已投票
    }
    
    // ============ 事件 ============
    
    event ProposalCreated(
        uint256 indexed proposalId,
        address indexed proposer,
        string description
    );
    
    event Voted(
        address indexed voter,
        uint256 indexed proposalId,
        bool support,
        uint256 weight
    );
    
    event ProposalExecuted(
        uint256 indexed proposalId
    );
    
    event DelegateChanged(
        address indexed delegator,
        address indexed fromDelegate,
        address indexed toDelegate
    );
    
    // ============ 构造函数 ============
    
    constructor(
        address _admin,
        address _stakingVault,
        uint256 _proposalThreshold
    ) {
        admin = _admin;
        stakingVault = _stakingVault;
        proposalThreshold = _proposalThreshold;
        votingPeriod = 7 days;
        timelock = 7 days;
    }
    
    // ============ 核心功能 ============
    
    /**
     * @notice 创建提案
     */
    function createProposal(
        string memory _description,
        bytes memory _callData,
        address _target
    ) external returns (uint256) {
        require(votingPower[msg.sender] >= proposalThreshold, "Below threshold");
        
        uint256 proposalId = proposalCount++;
        
        proposals[proposalId] = Proposal({
            proposer: msg.sender,
            target: _target,
            callData: _callData,
            description: _description,
            forVotes: 0,
            againstVotes: 0,
            startTime: block.timestamp,
            endTime: block.timestamp + votingPeriod,
            quorum: 0,
            state: ProposalState.Active,
            executed: false,
            canceled: false
        });
        
        emit ProposalCreated(proposalId, msg.sender, _description);
        return proposalId;
    }
    
    /**
     * @notice 投票
     */
    function vote(uint256 _proposalId, bool _support) external {
        require(_proposalId < proposalCount, "Invalid proposal");
        Proposal storage proposal = proposals[_proposalId];
        require(proposal.state == ProposalState.Active, "Not active");
        require(block.timestamp < proposal.endTime, "Voting ended");
        require(!votes[_proposalId][msg.sender].voted, "Already voted");
        
        uint256 weight = votingPower[msg.sender];
        require(weight > 0, "No voting power");
        
        votes[_proposalId][msg.sender] = Vote({
            support: _support,
            weight: weight,
            voted: true
        });
        
        if (_support) {
            proposal.forVotes += weight;
        } else {
            proposal.againstVotes += weight;
        }
        
        emit Voted(msg.sender, _proposalId, _support, weight);
    }
    
    /**
     * @notice 执行提案
     */
    function executeProposal(uint256 _proposalId) external {
        require(_proposalId < proposalCount, "Invalid proposal");
        Proposal storage proposal = proposals[_proposalId];
        require(proposal.state == ProposalState.Active, "Not active");
        require(block.timestamp >= proposal.endTime, "Voting not ended");
        
        // 计算投票结果
        if (proposal.forVotes > proposal.againstVotes) {
            proposal.state = ProposalState.Succeeded;
        } else {
            proposal.state = ProposalState.Defeated;
        }
        
        require(proposal.state == ProposalState.Succeeded, "Proposal defeated");
        
        // 时间锁
        proposal.startTime = block.timestamp;
        proposal.endTime = block.timestamp + timelock;
        proposal.state = ProposalState.Queued;
        
        // 执行
        if (proposal.callData.length > 0) {
            (bool success, ) = proposal.target.call(proposal.callData);
            require(success, "Execution failed");
        }
        
        proposal.executed = true;
        proposal.state = ProposalState.Executed;
        
        emit ProposalExecuted(_proposalId);
    }
    
    /**
     * @notice 委托投票
     */
    function delegate(address _delegatee) external {
        address currentDelegate = delegates[msg.sender];
        delegates[msg.sender] = _delegatee;
        emit DelegateChanged(msg.sender, currentDelegate, _delegatee);
    }
    
    /**
     * @notice 更新投票权重
     */
    function updateVotingPower(address _account, uint256 _newPower) external {
        require(msg.sender == admin || msg.sender == stakingVault, "Not authorized");
        votingPower[_account] = _newPower;
    }
    
    /**
     * @notice 获取提案信息
     */
    function getProposalInfo(uint256 _proposalId) external view returns (
        address proposer,
        string memory description,
        uint256 forVotes,
        uint256 againstVotes,
        uint256 startTime,
        uint256 endTime,
        ProposalState state
    ) {
        Proposal memory proposal = proposals[_proposalId];
        return (
            proposal.proposer,
            proposal.description,
            proposal.forVotes,
            proposal.againstVotes,
            proposal.startTime,
            proposal.endTime,
            proposal.state
        );
    }
}
