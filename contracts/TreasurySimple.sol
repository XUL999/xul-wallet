// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

/**
 * @title TreasurySimple
 * @dev XUL 社区金库 - 简化稳定版
 */
contract TreasurySimple {
    // ============ 状态变量 ============
    address public admin;
    address public governance;
    uint256 public totalBalance;
    uint256 public totalGrantsPaid;
    uint256 public grantCount;
    uint256 public singleGrantLimit = 100 * 10**18;
    uint256 public requiredApprovals = 1;
    
    // ============ 拨款状态 ============
    enum GrantState { Pending, Approved, Rejected, Paid, Canceled }
    
    // ============ 拨款结构 ============
    struct Grant {
        uint256 id;
        address applicant;
        uint256 amount;
        string description;
        uint256 requestedAt;
        GrantState state;
        bool paid;
    }
    
    mapping(uint256 => Grant) public grants;
    mapping(uint256 => mapping(address => bool)) public approvals;
    mapping(address => bool) public isSpender;
    
    // ============ 事件 ============
    event GrantRequested(uint256 indexed id, address applicant, uint256 amount, string description);
    event GrantApproved(uint256 indexed id, address approver);
    event GrantRejected(uint256 indexed id, address rejecter);
    event GrantPaid(uint256 indexed id, address recipient, uint256 amount);
    event SpenderUpdated(address indexed spender, bool status);
    event GovernanceUpdated(address indexed oldGov, address indexed newGov);
    
    // ============ 错误 ============
    error Unauthorized();
    error GrantNotFound();
    error AlreadyProcessed();
    error InsufficientBalance();
    error ExceedsLimit();
    error TransferFailed();
    
    constructor() {
        admin = msg.sender;
        isSpender[msg.sender] = true;
    }
    
    // ============ 核心功能 ============
    
    function requestGrant(string memory description) external payable returns (uint256) {
        require(msg.value > 0, "Zero amount");
        require(msg.value <= singleGrantLimit, "Exceeds limit");
        
        grantCount++;
        uint256 id = grantCount;
        
        grants[id] = Grant({
            id: id,
            applicant: msg.sender,
            amount: msg.value,
            description: description,
            requestedAt: block.timestamp,
            state: GrantState.Pending,
            paid: false
        });
        
        totalBalance += msg.value;
        
        emit GrantRequested(id, msg.sender, msg.value, description);
        return id;
    }
    
    function approveGrant(uint256 grantId) external onlyGovernanceOrAdmin {
        Grant storage g = grants[grantId];
        require(g.id != 0, "Grant not found");
        require(g.state == GrantState.Pending, "Not pending");
        
        approvals[grantId][msg.sender] = true;
        
        uint256 count = _getApprovalCount(grantId);
        if (count >= requiredApprovals) {
            g.state = GrantState.Approved;
        }
        
        emit GrantApproved(grantId, msg.sender);
    }
    
    function rejectGrant(uint256 grantId) external onlyGovernanceOrAdmin {
        Grant storage g = grants[grantId];
        require(g.id != 0, "Grant not found");
        require(g.state == GrantState.Pending, "Not pending");
        
        g.state = GrantState.Rejected;
        emit GrantRejected(grantId, msg.sender);
    }
    
    function payGrant(uint256 grantId) external onlySpender whenNotPaused {
        Grant storage g = grants[grantId];
        require(g.id != 0, "Grant not found");
        require(g.state == GrantState.Approved, "Not approved");
        require(!g.paid, "Already paid");
        require(totalBalance >= g.amount, "Insufficient balance");
        
        g.paid = true;
        g.state = GrantState.Paid;
        totalBalance -= g.amount;
        totalGrantsPaid += g.amount;
        
        (bool success, ) = payable(g.applicant).call{value: g.amount}("");
        require(success, "Transfer failed");
        
        emit GrantPaid(grantId, g.applicant, g.amount);
    }
    
    // ============ 运营提款 ============
    
    function withdrawForOperations(uint256 amount, string memory description) external onlySpender whenNotPaused {
        require(totalBalance >= amount, "Insufficient balance");
        
        totalBalance -= amount;
        
        (bool success, ) = payable(admin).call{value: amount}("");
        require(success, "Transfer failed");
        
        emit OperationsWithdraw(amount, description);
    }
    
    event OperationsWithdraw(uint256 amount, string description);
    
    // ============ 查询 ============
    
    function getGrant(uint256 id) external view returns (Grant memory) {
        return grants[id];
    }
    
    function getPendingGrants() external view returns (uint256[] memory) {
        uint256 count = 0;
        for (uint i = 1; i <= grantCount; i++) {
            if (grants[i].state == GrantState.Pending) count++;
        }
        
        uint256[] memory pending = new uint256[](count);
        uint256 index = 0;
        for (uint i = 1; i <= grantCount; i++) {
            if (grants[i].state == GrantState.Pending) {
                pending[index++] = i;
            }
        }
        return pending;
    }
    
    // ============ 修饰符 ============
    
    modifier onlyGovernanceOrAdmin() {
        if (msg.sender != admin && msg.sender != governance) revert Unauthorized();
        _;
    }
    
    modifier onlySpender() {
        if (!isSpender[msg.sender] && msg.sender != admin) revert Unauthorized();
        _;
    }
    
    modifier whenNotPaused() {
        // 可添加暂停逻辑
        _;
    }
    
    // ============ 内部函数 ============
    
    function _getApprovalCount(uint256 grantId) internal view returns (uint256) {
        uint256 count = 0;
        if (approvals[grantId][admin]) count++;
        if (governance != address(0) && approvals[grantId][governance]) count++;
        return count;
    }
    
    // ============ 管理 ============
    
    function setGovernance(address _governance) external {
        require(msg.sender == admin, "Not admin");
        emit GovernanceUpdated(governance, _governance);
        governance = _governance;
    }
    
    function setSpender(address spender, bool status) external {
        require(msg.sender == admin, "Not admin");
        isSpender[spender] = status;
        emit SpenderUpdated(spender, status);
    }
    
    function setSingleGrantLimit(uint256 limit) external {
        require(msg.sender == admin, "Not admin");
        singleGrantLimit = limit;
    }
    
    function transferAdmin(address newAdmin) external {
        require(msg.sender == admin, "Not admin");
        admin = newAdmin;
    }
    
    // ============ 接收 ETH ============
    receive() external payable {
        totalBalance += msg.value;
    }
}
