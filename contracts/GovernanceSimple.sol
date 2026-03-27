// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

contract GovernanceSimple {
    address public admin;
    address public stakingVault;
    address public treasury;
    uint256 public proposalCount;
    uint256 public quorumVotes = 1000000 * 10**18;
    uint256 public votingPeriod = 7 days;
    
    enum ProposalState { Pending, Active, Defeated, Succeeded, Executed, Canceled }
    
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
    }
    
    mapping(uint256 => Proposal) public proposals;
    mapping(uint256 => mapping(address => bool)) public hasVoted;
    
    event ProposalCreated(uint256 id, address proposer, string description);
    event VoteCast(address voter, uint256 proposalId, bool support, uint256 weight);
    event ProposalExecuted(uint256 id);
    
    constructor() {
        admin = msg.sender;
    }
    
    function createProposal(
        address[] memory t, 
        uint256[] memory v, 
        bytes[] memory c, 
        string memory d
    ) external returns (uint256) {
        require(t.length == v.length && t.length == c.length, "Length mismatch");
        
        proposalCount++;
        uint256 id = proposalCount;
        
        proposals[id] = Proposal({
            id: id,
            proposer: msg.sender,
            targets: t,
            values: v,
            calldatas: c,
            description: d,
            startTime: block.timestamp,
            endTime: block.timestamp + votingPeriod,
            forVotes: 0,
            againstVotes: 0,
            canceled: false,
            executed: false
        });
        
        emit ProposalCreated(id, msg.sender, d);
        return id;
    }
    
    function castVote(uint256 pid, bool support) external {
        Proposal storage p = proposals[pid];
        require(p.id != 0, "Proposal not found");
        require(block.timestamp <= p.endTime, "Voting ended");
        require(!hasVoted[pid][msg.sender], "Already voted");
        
        // 直接获取质押量，不依赖外部接口
        uint256 weight = 0;
        if (stakingVault != address(0)) {
            (bool success, bytes memory data) = stakingVault.call(
                abi.encodeWithSignature("getStakeAmount(address)", msg.sender)
            );
            if (success && data.length >= 32) {
                weight = abi.decode(data, (uint256));
            }
        }
        
        require(weight > 0, "No voting power");
        hasVoted[pid][msg.sender] = true;
        
        if (support) {
            p.forVotes += weight;
        } else {
            p.againstVotes += weight;
        }
        
        emit VoteCast(msg.sender, pid, support, weight);
    }
    
    function executeProposal(uint256 pid) external {
        Proposal storage p = proposals[pid];
        require(p.id != 0, "Proposal not found");
        require(block.timestamp > p.endTime, "Voting not ended");
        require(p.forVotes + p.againstVotes >= quorumVotes, "No quorum");
        require(p.forVotes > p.againstVotes, "Not passed");
        require(!p.executed, "Already executed");
        
        p.executed = true;
        
        for (uint i = 0; i < p.targets.length; i++) {
            (bool success, ) = p.targets[i].call{value: p.values[i]}(p.calldatas[i]);
            require(success, "Execution failed");
        }
        
        emit ProposalExecuted(pid);
    }
    
    function getProposalState(uint256 pid) external view returns (ProposalState) {
        if (pid == 0 || pid > proposalCount) return ProposalState.Pending;
        Proposal storage p = proposals[pid];
        if (p.executed) return ProposalState.Executed;
        if (p.canceled) return ProposalState.Canceled;
        if (block.timestamp <= p.endTime) return ProposalState.Active;
        if (p.forVotes + p.againstVotes < quorumVotes) return ProposalState.Defeated;
        if (p.forVotes <= p.againstVotes) return ProposalState.Defeated;
        return ProposalState.Succeeded;
    }
    
    function setStakingVault(address v) external {
        require(msg.sender == admin, "Not admin");
        stakingVault = v;
    }
    
    function setTreasury(address t) external {
        require(msg.sender == admin, "Not admin");
        treasury = t;
    }
    
    function setQuorum(uint256 q) external {
        require(msg.sender == admin, "Not admin");
        quorumVotes = q;
    }
    
    function transferAdmin(address a) external {
        require(msg.sender == admin, "Not admin");
        admin = a;
    }
}
