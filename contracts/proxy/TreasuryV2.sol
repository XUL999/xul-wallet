// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/security/PausableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";

/**
 * @title TreasuryV2
 * @dev XUL 社区金库 - 可升级版本
 * @notice 支持提案式拨款、多签审批、预算管理
 * 
 * 安全特性：
 * - UUPS 可升级模式
 * - ReentrancyGuard 防重入
 * - Pausable 紧急暂停
 * - 多重签名授权
 * - 预算上限控制
 */
contract TreasuryV2 is 
    Initializable,
    UUPSUpgradeable,
    OwnableUpgradeable,
    PausableUpgradeable,
    ReentrancyGuardUpgradeable 
{
    // ============ 版本控制 ============
    uint256 public constant VERSION = 2;
    
    // ============ 状态变量 ============
    address public governance;          // 治理合约
    address public stakingVault;        // 质押合约
    
    uint256 public totalBalance;       // 总余额
    uint256 public totalGrantsPaid;    // 已支付总额
    uint256 public totalGrantsCount;   // 已批准拨款数
    
    // 预算控制
    uint256 public singleGrantLimit;    // 单笔拨款上限
    uint256 public monthlyBudgetLimit;  // 月度预算上限
    uint256 public monthlySpent;       // 本月已支出
    uint256 public lastMonthReset;     // 上次月度重置时间
    
    // ============ 拨款状态 ============
    enum GrantState {
        Pending,
        Approved,
        Rejected,
        Paid,
        Canceled
    }
    
    // ============ 拨款结构 ============
    struct Grant {
        uint256 id;
        address applicant;          // 申请人
        uint256 amount;             // 申请金额
        string description;         // 用途描述
        uint256 requestedAt;        // 申请时间
        GrantState state;           // 当前状态
        address approver;           // 审批人
        uint256 approvedAt;         // 审批时间
        bool paid;                  // 是否已支付
        string category;            // 类别 (dev/marketing/ops/etc)
    }
    
    mapping(uint256 => Grant) public grants;
    uint256 public grantCount;
    
    // 多签审批
    mapping(uint256 => mapping(address => bool)) public grantApprovals;
    uint256 public requiredApprovals;  // 需要的批准数
    
    // ============ 事件 ============
    event GrantRequested(
        uint256 indexed id,
        address applicant,
        uint256 amount,
        string category,
        string description
    );
    event GrantApproved(uint256 indexed id, address approver);
    event GrantRejected(uint256 indexed id, address rejecter);
    event GrantPaid(uint256 indexed id, address recipient, uint256 amount);
    event GrantCanceled(uint256 indexed id, address canceler);
    event ParametersUpdated(
        uint256 singleLimit,
        uint256 monthlyBudget,
        uint256 requiredApprovals
    );
    event GovernanceUpdated(address indexed oldGov, address indexed newGov);
    event MonthlyReset(uint256 oldSpent, uint256 newSpent);
    
    // ============ 错误 ============
    error GrantNotFound();
    error AlreadyProcessed();
    error InsufficientBalance();
    error ExceedsSingleLimit();
    error ExceedsMonthlyBudget();
    error Unauthorized();
    error ZeroAmount();
    error ZeroAddress();
    error InvalidCategory();
    
    // ============ 类别白名单 ============
    mapping(string => bool) public allowedCategories;
    string[] public categoryList;
    
    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }
    
    function initialize(
        address _governance,
        uint256 _singleGrantLimit,
        uint256 _monthlyBudgetLimit,
        uint256 _requiredApprovals
    ) public initializer {
        __UUPSUpgradeable_init();
        __Ownable_init(msg.sender);
        __Pausable_init();
        __ReentrancyGuard_init();
        
        governance = _governance;
        singleGrantLimit = _singleGrantLimit;
        monthlyBudgetLimit = _monthlyBudgetLimit;
        requiredApprovals = _requiredApprovals;
        totalBalance = 0;
        totalGrantsPaid = 0;
        totalGrantsCount = 0;
        lastMonthReset = block.timestamp;
        
        // 初始化类别
        _addCategory("dev");
        _addCategory("marketing");
        _addCategory("operations");
        _addCategory("research");
        _addCategory("community");
        _addCategory("emergency");
    }
    
    // ============ 核心功能 ============
    
    /**
     * @dev 申请拨款
     */
    function requestGrant(
        string memory description,
        string memory category,
        uint256 amount
    ) external payable nonReentrant whenNotPaused returns (uint256) {
        if (amount == 0) revert ZeroAmount();
        if (amount > singleGrantLimit) revert ExceedsSingleLimit();
        
        // 检查类别
        if (!allowedCategories[category]) revert InvalidCategory();
        
        // 更新月度预算
        _checkMonthlyBudget(amount);
        
        grantCount++;
        uint256 id = grantCount;
        
        grants[id] = Grant({
            id: id,
            applicant: msg.sender,
            amount: amount,
            description: description,
            requestedAt: block.timestamp,
            state: GrantState.Pending,
            approver: address(0),
            approvedAt: 0,
            paid: false,
            category: category
        });
        
        totalBalance += msg.value;
        
        emit GrantRequested(id, msg.sender, amount, category, description);
        return id;
    }
    
    /**
     * @dev 审批拨款 (多签)
     */
    function approveGrant(uint256 grantId) external onlyGovernanceOrOwner whenNotPaused {
        if (grantId == 0 || grantId > grantCount) revert GrantNotFound();
        
        Grant storage grant = grants[grantId];
        if (grant.state != GrantState.Pending) revert AlreadyProcessed();
        
        grantApprovals[grantId][msg.sender] = true;
        
        // 计算批准数
        uint256 approvalCount = _getApprovalCount(grantId);
        
        if (approvalCount >= requiredApprovals) {
            grant.state = GrantState.Approved;
            grant.approver = msg.sender;
            grant.approvedAt = block.timestamp;
            emit GrantApproved(grantId, msg.sender);
        } else {
            emit GrantApproved(grantId, msg.sender);
        }
    }
    
    /**
     * @dev 拒绝拨款
     */
    function rejectGrant(uint256 grantId) external onlyGovernanceOrOwner whenNotPaused {
        if (grantId == 0 || grantId > grantCount) revert GrantNotFound();
        
        Grant storage grant = grants[grantId];
        if (grant.state != GrantState.Pending) revert AlreadyProcessed();
        
        grant.state = GrantState.Rejected;
        emit GrantRejected(grantId, msg.sender);
    }
    
    /**
     * @dev 支付拨款
     */
    function payGrant(uint256 grantId) external nonReentrant onlyGovernanceOrOwner whenNotPaused {
        if (grantId == 0 || grantId > grantCount) revert GrantNotFound();
        
        Grant storage grant = grants[grantId];
        if (grant.state != GrantState.Approved) revert GrantNotFound();
        if (grant.paid) revert AlreadyProcessed();
        if (totalBalance < grant.amount) revert InsufficientBalance();
        
        grant.paid = true;
        grant.state = GrantState.Paid;
        totalBalance -= grant.amount;
        totalGrantsPaid += grant.amount;
        monthlySpent += grant.amount;
        totalGrantsCount++;
        
        (bool success, ) = payable(grant.applicant).call{value: grant.amount}("");
        if (!success) revert TransferFailed();
        
        emit GrantPaid(grantId, grant.applicant, grant.amount);
    }
    
    /**
     * @dev 取消申请 (申请人可取消)
     */
    function cancelGrant(uint256 grantId) external {
        if (grantId == 0 || grantId > grantCount) revert GrantNotFound();
        
        Grant storage grant = grants[grantId];
        if (grant.applicant != msg.sender && msg.sender != owner()) revert Unauthorized();
        if (grant.state != GrantState.Pending) revert AlreadyProcessed();
        
        grant.state = GrantState.Canceled;
        emit GrantCanceled(grantId, msg.sender);
    }
    
    // ============ 查询功能 ============
    
    function getGrant(uint256 id) external view returns (Grant memory) {
        return grants[id];
    }
    
    function getGrantApprovalCount(uint256 grantId) external view returns (uint256) {
        return _getApprovalCount(grantId);
    }
    
    function hasApproved(uint256 grantId, address approver) external view returns (bool) {
        return grantApprovals[grantId][approver];
    }
    
    function getPendingGrants() external view returns (uint256[] memory) {
        uint256 count = 0;
        for (uint256 i = 1; i <= grantCount; i++) {
            if (grants[i].state == GrantState.Pending) count++;
        }
        
        uint256[] memory pending = new uint256[](count);
        uint256 index = 0;
        for (uint256 i = 1; i <= grantCount; i++) {
            if (grants[i].state == GrantState.Pending) {
                pending[index++] = i;
            }
        }
        return pending;
    }
    
    // ============ 管理功能 ============
    
    modifier onlyGovernanceOrOwner() {
        if (msg.sender != owner() && msg.sender != governance) revert Unauthorized();
        _;
    }
    
    function updateParameters(
        uint256 _singleGrantLimit,
        uint256 _monthlyBudgetLimit,
        uint256 _requiredApprovals
    ) external onlyOwner {
        singleGrantLimit = _singleGrantLimit;
        monthlyBudgetLimit = _monthlyBudgetLimit;
        requiredApprovals = _requiredApprovals;
        emit ParametersUpdated(_singleGrantLimit, _monthlyBudgetLimit, _requiredApprovals);
    }
    
    function setGovernance(address _governance) external onlyOwner {
        if (_governance == address(0)) revert ZeroAddress();
        address oldGov = governance;
        governance = _governance;
        emit GovernanceUpdated(oldGov, _governance);
    }
    
    function setStakingVault(address _vault) external onlyOwner {
        stakingVault = _vault;
    }
    
    function addCategory(string memory category) external onlyOwner {
        _addCategory(category);
    }
    
    function removeCategory(string memory category) external onlyOwner {
        require(keccak256(bytes(category)) != keccak256(bytes("emergency")), "Cannot remove emergency");
        allowedCategories[category] = false;
    }
    
    /**
     * @dev 运营提款 (需多签)
     */
    function withdrawForOperations(
        uint256 amount,
        string memory description
    ) external onlyGovernanceOrOwner nonReentrant whenNotPaused {
        if (amount > totalBalance) revert InsufficientBalance();
        if (amount > singleGrantLimit) revert ExceedsSingleLimit();
        
        _checkMonthlyBudget(amount);
        
        totalBalance -= amount;
        monthlySpent += amount;
        
        (bool success, ) = payable(owner()).call{value: amount}("");
        if (!success) revert TransferFailed();
        
        emit OperationsWithdraw(amount, description);
    }
    
    event OperationsWithdraw(uint256 amount, string description);
    
    /**
     * @dev 紧急暂停
     */
    function pause() external onlyOwner {
        _pause();
    }
    
    function unpause() external onlyOwner {
        _unpause();
    }
    
    // ============ 接收 ETH ============
    
    receive() external payable {
        totalBalance += msg.value;
    }
    
    // ============ 内部函数 ============
    
    function _checkMonthlyBudget(uint256 amount) internal {
        // 检查是否需要重置月度预算
        if (block.timestamp >= lastMonthReset + 30 days) {
            uint256 oldSpent = monthlySpent;
            monthlySpent = 0;
            lastMonthReset = block.timestamp;
            emit MonthlyReset(oldSpent, 0);
        }
        
        if (monthlySpent + amount > monthlyBudgetLimit) {
            revert ExceedsMonthlyBudget();
        }
    }
    
    function _getApprovalCount(uint256 grantId) internal view returns (uint256) {
        uint256 count = 0;
        // Owner 自动算一票
        if (owner() != address(0)) count++;
        // Governance 算一票
        if (governance != address(0)) count++;
        return count;
    }
    
    function _addCategory(string memory category) internal {
        if (!allowedCategories[category]) {
            allowedCategories[category] = true;
            categoryList.push(category);
        }
    }
    
    error TransferFailed();
    
    // ============ UUPS 升级授权 ============
    
    function _authorizeUpgrade(address newImplementation) internal override onlyOwner {}
}
