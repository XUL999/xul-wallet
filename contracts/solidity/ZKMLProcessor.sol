// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

/**
 * @title ZKMLProcessor
 * @dev ZKML 零知识机器学习验证层 - Phase 5
 * 支持 ZK 证明提交、验证和争议解决
 */
contract ZKMLProcessor {
    
    // ============ 状态变量 ============
    
    /// @notice 管理员
    address public admin;
    
    /// @notice 治理合约
    address public governance;
    
    /// @notice 验证者列表
    mapping(address => bool) public verifiers;
    address[] public verifierList;
    
    /// @notice 验证者数量要求
    uint256 public verifierThreshold;
    
    /// @notice ZK 证明记录
    mapping(bytes32 => ProofRecord) public proofs;
    
    /// @notice 争议记录
    mapping(bytes32 => Dispute) public disputes;
    bytes32[] public disputeList;
    uint256 public disputeCount;
    
    // ============ 数据结构 ============
    
    enum ProofStatus { 
        Pending, 
        Verified, 
        Rejected, 
        Disputed, 
        Resolved 
    }
    
    enum DisputeStatus {
        Open,
        Voted,
        Resolved
    }
    
    struct ProofRecord {
        bytes32 inputHash;         // 输入哈希
        bytes32 outputHash;        // 输出哈希
        address submitter;          // 提交者
        ProofStatus status;        // 状态
        bytes proofData;           // 证明数据
        uint256 submissionTime;    // 提交时间
        uint256 verificationVotes; // 验证投票
        uint256 rejectionVotes;    // 拒绝投票
        mapping(address => bool) voted;
    }
    
    struct Dispute {
        bytes32 proofHash;          // 关联的证明哈希
        address challenger;         // 挑战者
        address responder;           // 回应者
        DisputeStatus status;       // 状态
        uint256 forChallenge;       // 支持挑战
        uint256 againstChallenge;  // 反对挑战
        bytes32 finalDecision;      // 最终决定
        uint256 createdAt;        // 创建时间
        uint256 resolvedAt;       // 解决时间
        mapping(address => bool) voted;
    }
    
    struct Vote {
        bool support;
        uint256 weight;
    }
    
    // ============ 事件 ============
    
    event ProofSubmitted(
        bytes32 indexed inputHash,
        bytes32 indexed outputHash,
        address indexed submitter
    );
    
    event ProofVerified(
        bytes32 indexed proofHash,
        uint256 verificationVotes
    );
    
    event ProofRejected(
        bytes32 indexed proofHash,
        uint256 rejectionVotes
    );
    
    event DisputeRaised(
        bytes32 indexed proofHash,
        address indexed challenger,
        bytes32 reason
    );
    
    event DisputeResolved(
        bytes32 indexed proofHash,
        bool upheld,
        bytes32 decision
    );
    
    event VerifierRegistered(address indexed verifier);
    event VerifierRemoved(address indexed verifier);
    
    // ============ 构造函数 ============
    
    constructor(address _admin) {
        admin = _admin;
        verifierThreshold = 2; // 默认需要2个验证者确认
    }
    
    // ============ 证明提交 ============
    
    /**
     * @notice 提交 ZK 证明
     * @param _inputHash 输入数据的哈希
     * @param _outputHash 输出结果的哈希
     * @param _proofData ZK 证明数据
     * @return proofHash 证明哈希
     */
    function submitProof(
        bytes32 _inputHash,
        bytes32 _outputHash,
        bytes memory _proofData
    ) external returns (bytes32 proofHash) {
        require(_inputHash != bytes32(0), "Invalid input hash");
        require(_outputHash != bytes32(0), "Invalid output hash");
        
        proofHash = keccak256(abi.encodePacked(_inputHash, _outputHash, msg.sender, block.timestamp));
        
        ProofRecord storage proof = proofs[proofHash];
        proof.inputHash = _inputHash;
        proof.outputHash = _outputHash;
        proof.submitter = msg.sender;
        proof.status = ProofStatus.Pending;
        proof.proofData = _proofData;
        proof.submissionTime = block.timestamp;
        proof.verificationVotes = 0;
        proof.rejectionVotes = 0;
        
        emit ProofSubmitted(_inputHash, _outputHash, msg.sender);
    }
    
    // ============ 验证投票 ============
    
    /**
     * @notice 验证者投票
     * @param _proofHash 证明哈希
     * @param _support true=验证通过, false=拒绝
     */
    function vote(
        bytes32 _proofHash,
        bool _support
    ) external {
        require(verifiers[msg.sender], "Not a verifier");
        require(proofs[_proofHash].status == ProofStatus.Pending, "Not pending");
        require(!proofs[_proofHash].voted[msg.sender], "Already voted");
        
        ProofRecord storage proof = proofs[_proofHash];
        proof.voted[msg.sender] = true;
        
        // 获取验证者权重（这里简化为1）
        uint256 weight = 1;
        
        if (_support) {
            proof.verificationVotes += weight;
            
            if (proof.verificationVotes >= verifierThreshold) {
                proof.status = ProofStatus.Verified;
                emit ProofVerified(_proofHash, proof.verificationVotes);
            }
        } else {
            proof.rejectionVotes += weight;
            
            if (proof.rejectionVotes >= verifierThreshold) {
                proof.status = ProofStatus.Rejected;
                emit ProofRejected(_proofHash, proof.rejectionVotes);
            }
        }
    }
    
    /**
     * @notice 批量投票（节省 Gas）
     */
    function voteBatch(
        bytes32[] memory _proofHashes,
        bool _support
    ) external {
        for (uint256 i = 0; i < _proofHashes.length; i++) {
            vote(_proofHashes[i], _support);
        }
    }
    
    // ============ 争议解决 ============
    
    /**
     * @notice 提出争议
     * @param _proofHash 证明哈希
     * @param _reason 争议原因
     */
    function raiseDispute(
        bytes32 _proofHash,
        bytes32 _reason
    ) external {
        require(proofs[_proofHash].status != ProofStatus.Pending, "Still pending");
        require(proofs[_proofHash].status != ProofStatus.Disputed, "Already disputed");
        
        ProofRecord storage proof = proofs[_proofHash];
        proof.status = ProofStatus.Disputed;
        
        bytes32 disputeHash = keccak256(abi.encodePacked(_proofHash, msg.sender, block.timestamp));
        
        Dispute storage dispute = disputes[disputeHash];
        dispute.proofHash = _proofHash;
        dispute.challenger = msg.sender;
        dispute.responder = proof.submitter;
        dispute.status = DisputeStatus.Open;
        dispute.forChallenge = 0;
        dispute.againstChallenge = 0;
        dispute.createdAt = block.timestamp;
        
        disputeList.push(disputeHash);
        disputeCount++;
        
        emit DisputeRaised(_proofHash, msg.sender, _reason);
    }
    
    /**
     * @notice 争议投票
     */
    function voteDispute(
        bytes32 _disputeHash,
        bool _supportChallenge
    ) external {
        require(verifiers[msg.sender], "Not a verifier");
        Dispute storage dispute = disputes[_disputeHash];
        require(dispute.status == DisputeStatus.Open, "Not open");
        require(!dispute.voted[msg.sender], "Already voted");
        
        dispute.voted[msg.sender] = true;
        
        uint256 weight = 1;
        
        if (_supportChallenge) {
            dispute.forChallenge += weight;
        } else {
            dispute.againstChallenge += weight;
        }
        
        // 简单多数决定
        if (dispute.forChallenge + dispute.againstChallenge >= verifierThreshold) {
            dispute.status = DisputeStatus.Resolved;
            dispute.resolvedAt = block.timestamp;
            
            bool upheld = dispute.forChallenge > dispute.againstChallenge;
            
            if (upheld) {
                proofs[dispute.proofHash].status = ProofStatus.Rejected;
                dispute.finalDecision = "Proof rejected by verifier majority";
            } else {
                proofs[dispute.proofHash].status = ProofStatus.Verified;
                dispute.finalDecision = "Proof upheld after dispute";
            }
            
            emit DisputeResolved(dispute.proofHash, upheld, dispute.finalDecision);
        }
    }
    
    // ============ 验证者管理 ============
    
    /**
     * @notice 注册验证者
     */
    function registerVerifier(address _verifier) external {
        require(msg.sender == admin || msg.sender == governance, "Not authorized");
        require(!verifiers[_verifier], "Already registered");
        
        verifiers[_verifier] = true;
        verifierList.push(_verifier);
        
        emit VerifierRegistered(_verifier);
    }
    
    /**
     * @notice 移除验证者
     */
    function removeVerifier(address _verifier) external {
        require(msg.sender == admin || msg.sender == governance, "Not authorized");
        require(verifiers[_verifier], "Not registered");
        
        verifiers[_verifier] = false;
        
        emit VerifierRemoved(_verifier);
    }
    
    /**
     * @notice 设置验证阈值
     */
    function setVerifierThreshold(uint256 _threshold) external {
        require(msg.sender == admin || msg.sender == governance, "Not authorized");
        require(_threshold > 0, "Invalid threshold");
        
        verifierThreshold = _threshold;
    }
    
    // ============ 查询函数 ============
    
    /**
     * @notice 获取证明信息
     */
    function getProofInfo(bytes32 _proofHash) external view returns (
        bytes32 inputHash,
        bytes32 outputHash,
        address submitter,
        ProofStatus status,
        uint256 submissionTime,
        uint256 verificationVotes,
        uint256 rejectionVotes
    ) {
        ProofRecord storage proof = proofs[_proofHash];
        return (
            proof.inputHash,
            proof.outputHash,
            proof.submitter,
            proof.status,
            proof.submissionTime,
            proof.verificationVotes,
            proof.rejectionVotes
        );
    }
    
    /**
     * @notice 获取争议信息
     */
    function getDisputeInfo(bytes32 _disputeHash) external view returns (
        bytes32 proofHash,
        address challenger,
        address responder,
        DisputeStatus status,
        uint256 forChallenge,
        uint256 againstChallenge,
        bytes32 finalDecision
    ) {
        Dispute storage dispute = disputes[_disputeHash];
        return (
            dispute.proofHash,
            dispute.challenger,
            dispute.responder,
            dispute.status,
            dispute.forChallenge,
            dispute.againstChallenge,
            dispute.finalDecision
        );
    }
    
    /**
     * @notice 获取验证者列表
     */
    function getVerifiers() external view returns (address[] memory) {
        return verifierList;
    }
    
    /**
     * @notice 检查是否为验证者
     */
    function isVerifier(address _addr) external view returns (bool) {
        return verifiers[_addr];
    }
    
    // ============ 管理函数 ============
    
    function setAdmin(address _admin) external {
        require(msg.sender == admin, "Not admin");
        admin = _admin;
    }
    
    function setGovernance(address _governance) external {
        require(msg.sender == admin, "Not admin");
        governance = _governance;
    }
}
