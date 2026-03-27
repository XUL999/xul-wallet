// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

/**
 * @title ComputeMarket
 * @dev 混合算力市场合约 - Phase 5
 * 支持任务发布、算力提供、结果结算
 */
contract ComputeMarket {
    
    // ============ 状态变量 ============
    
    /// @notice 管理员
    address public admin;
    
    /// @notice 治理合约
    address public governance;
    
    /// @notice 支付代币地址
    address public paymentToken;
    
    /// @notice 任务数量
    uint256 public taskCount;
    
    /// @notice 任务记录
    mapping(uint256 => Task) public tasks;
    
    /// @notice 用户任务列表
    mapping(address => uint256[]) public userTasks;
    
    /// @notice 算力提供商列表
    mapping(address => ComputeProvider) public providers;
    address[] public providerList;
    
    /// @notice 任务结果
    mapping(uint256 => TaskResult) public results;
    
    // ============ 数据结构 ============
    
    enum TaskStatus { 
        Pending, 
        Accepted, 
        Completed, 
        Cancelled, 
        Dispute 
    }
    
    enum SourceType { 
        Decentralized,  // 去中心化算力 (Render Network 等)
        Centralized     // 中心化云算力
    }
    
    enum TaskType {
        AIInference,    // AI 推理
        AITraining,     // AI 训练
        Rendering,      // 渲染
        Storage,       // 存储
        General         // 通用计算
    }
    
    struct Task {
        address creator;             // 任务创建者
        uint256 taskId;           // 任务ID
        bytes32 taskHash;         // 任务哈希
        string metadata;          // 任务元数据
        TaskType taskType;       // 任务类型
        SourceType preferredSource; // 偏好算力源
        uint256 reward;           // 奖励金额
        uint256 deadline;         // 截止时间
        TaskStatus status;        // 状态
        address acceptedProvider; // 接单提供商
        uint256 createdAt;       // 创建时间
    }
    
    struct TaskResult {
        uint256 taskId;           // 任务ID
        address provider;         // 提供商
        bytes resultData;       // 结果数据
        bytes32 resultHash;      // 结果哈希
        uint256 submittedAt;    // 提交时间
        bool accepted;          // 是否被接受
        uint256 finalReward;     // 最终奖励
    }
    
    struct ComputeProvider {
        address addr;              // 提供商地址
        string name;             // 提供商名称
        SourceType sourceType;    // 算力类型
        uint256 reliability;    // 可靠性评分
        uint256 totalTasks;     // 总完成任务数
        uint256 successfulTasks; // 成功任务数
        bool active;           // 是否活跃
        uint256 registeredAt;   // 注册时间
    }
    
    // ============ 事件 ============
    
    event TaskPosted(
        uint256 indexed taskId,
        address indexed creator,
        TaskType taskType,
        uint256 reward
    );
    
    event TaskAccepted(
        uint256 indexed taskId,
        address indexed provider
    );
    
    event TaskCompleted(
        uint256 indexed taskId,
        address indexed provider,
        uint256 reward
    );
    
    event TaskCancelled(
        uint256 indexed taskId
    );
    
    event ProviderRegistered(
        address indexed provider,
        string name,
        SourceType sourceType
    );
    
    event ProviderUpdated(
        address indexed provider,
        uint256 newReliability
    );
    
    event DisputeRaised(
        uint256 indexed taskId,
        address indexed raiser,
        string reason
    );
    
    event DisputeResolved(
        uint256 indexed taskId,
        bool taskValid,
        uint256 providerReward,
        uint256 creatorPenalty
    );
    
    // ============ 构造函数 ============
    
    constructor(address _admin, address _paymentToken) {
        admin = _admin;
        paymentToken = _paymentToken;
    }
    
    // ============ 任务发布 ============
    
    /**
     * @notice 发布计算任务
     * @param _taskHash 任务数据哈希
     * @param _metadata 任务元数据
     * @param _taskType 任务类型
     * @param _preferredSource 偏好算力源
     * @param _duration 预计时长（秒）
     */
    function postTask(
        bytes32 _taskHash,
        string memory _metadata,
        TaskType _taskType,
        SourceType _preferredSource,
        uint256 _duration
    ) external payable returns (uint256 taskId) {
        require(_taskHash != bytes32(0), "Invalid task hash");
        require(msg.value >= 0.01 ether, "Minimum reward required");
        
        taskId = taskCount++;
        
        tasks[taskId] = Task({
            creator: msg.sender,
            taskId: taskId,
            taskHash: _taskHash,
            metadata: _metadata,
            taskType: _taskType,
            preferredSource: _preferredSource,
            reward: msg.value,
            deadline: block.timestamp + _duration,
            status: TaskStatus.Pending,
            acceptedProvider: address(0),
            createdAt: block.timestamp
        });
        
        userTasks[msg.sender].push(taskId);
        
        emit TaskPosted(taskId, msg.sender, _taskType, msg.value);
    }
    
    /**
     * @notice 接受任务（算力提供商）
     */
    function acceptTask(uint256 _taskId) external {
        require(_taskId < taskCount, "Invalid task ID");
        Task storage task = tasks[_taskId];
        require(task.status == TaskStatus.Pending, "Not pending");
        require(block.timestamp < task.deadline, "Task expired");
        require(providers[msg.sender].active, "Not a provider");
        
        task.status = TaskStatus.Accepted;
        task.acceptedProvider = msg.sender;
        
        providers[msg.sender].totalTasks++;
        
        emit TaskAccepted(_taskId, msg.sender);
    }
    
    /**
     * @notice 提交任务结果
     */
    function completeTask(
        uint256 _taskId,
        bytes memory _resultData
    ) external {
        require(_taskId < taskCount, "Invalid task ID");
        Task storage task = tasks[_taskId];
        require(task.status == TaskStatus.Accepted, "Not accepted");
        require(task.acceptedProvider == msg.sender, "Not the accepted provider");
        
        bytes32 resultHash = keccak256(abi.encodePacked(_resultData, block.timestamp));
        
        task.status = TaskStatus.Completed;
        
        results[_taskId] = TaskResult({
            taskId: _taskId,
            provider: msg.sender,
            resultData: _resultData,
            resultHash: resultHash,
            submittedAt: block.timestamp,
            accepted: false,
            finalReward: 0
        });
        
        providers[msg.sender].successfulTasks++;
        
        emit TaskCompleted(_taskId, msg.sender, task.reward);
    }
    
    /**
     * @notice 接受结果并支付
     */
    function acceptResult(uint256 _taskId) external {
        require(_taskId < taskCount, "Invalid task ID");
        Task storage task = tasks[_taskId];
        require(task.creator == msg.sender, "Not task creator");
        require(task.status == TaskStatus.Completed, "Task not completed");
        
        TaskResult storage result = results[_taskId];
        require(!result.accepted, "Already accepted");
        
        result.accepted = true;
        result.finalReward = task.reward;
        
        // 支付提供商
        (bool success, ) = payable(result.provider).call{value: task.reward}("");
        require(success, "Payment failed");
    }
    
    /**
     * @notice 取消任务
     */
    function cancelTask(uint256 _taskId) external {
        require(_taskId < taskCount, "Invalid task ID");
        Task storage task = tasks[_taskId];
        require(task.creator == msg.sender, "Not task creator");
        require(task.status == TaskStatus.Pending, "Cannot cancel");
        
        uint256 refund = task.reward;
        task.status = TaskStatus.Cancelled;
        
        // 如果有接受者，退还一半奖励作为补偿
        if (task.acceptedProvider != address(0)) {
            (bool success, ) = payable(task.acceptedProvider).call{value: refund / 2}("");
            require(success, "Compensation failed");
            refund = refund / 2;
        }
        
        // 退还剩余奖励
        if (refund > 0) {
            (bool refundSuccess, ) = payable(msg.sender).call{value: refund}("");
            require(refundSuccess, "Refund failed");
        }
        
        emit TaskCancelled(_taskId);
    }
    
    // ============ 争议解决 ============
    
    /**
     * @notice 提出争议
     */
    function raiseDispute(uint256 _taskId, string memory _reason) external {
        require(_taskId < taskCount, "Invalid task ID");
        Task storage task = tasks[_taskId];
        require(task.creator == msg.sender || task.acceptedProvider == msg.sender, "Not involved");
        
        task.status = TaskStatus.Dispute;
        
        emit DisputeRaised(_taskId, msg.sender, _reason);
    }
    
    /**
     * @notice 解决争议
     */
    function resolveDispute(
        uint256 _taskId,
        bool _taskValid,
        uint256 _providerReward
    ) external {
        require(msg.sender == admin || msg.sender == governance, "Not authorized");
        require(_taskId < taskCount, "Invalid task ID");
        require(tasks[_taskId].status == TaskStatus.Dispute, "Not in dispute");
        
        Task storage task = tasks[_taskId];
        TaskResult storage result = results[_taskId];
        
        uint256 totalReward = task.reward;
        
        if (_taskValid) {
            // 任务有效，支付提供商
            (bool success, ) = payable(task.acceptedProvider).call{value: _providerReward}("");
            require(success, "Payment failed");
            
            // 退还剩余给创建者
            if (totalReward > _providerReward) {
                (bool refund, ) = payable(task.creator).call{value: totalReward - _providerReward}("");
                require(refund, "Refund failed");
            }
        } else {
            // 任务无效，退还全部给创建者
            (bool refund, ) = payable(task.creator).call{value: totalReward}("");
            require(refund, "Refund failed");
        }
        
        emit DisputeResolved(_taskId, _taskValid, _providerReward, totalReward - _providerReward);
    }
    
    // ============ 算力提供商管理 ============
    
    /**
     * @notice 注册为算力提供商
     */
    function registerAsProvider(
        string memory _name,
        SourceType _sourceType
    ) external returns (bool) {
        require(bytes(_name).length > 0, "Name required");
        
        ComputeProvider storage provider = providers[msg.sender];
        require(!provider.active, "Already registered");
        
        provider.addr = msg.sender;
        provider.name = _name;
        provider.sourceType = _sourceType;
        provider.reliability = 50; // 初始 50%
        provider.totalTasks = 0;
        provider.successfulTasks = 0;
        provider.active = true;
        provider.registeredAt = block.timestamp;
        
        providerList.push(msg.sender);
        
        emit ProviderRegistered(msg.sender, _name, _sourceType);
        return true;
    }
    
    /**
     * @notice 更新提供商状态
     */
    function updateProviderStatus(bool _active) external {
        require(providers[msg.sender].active, "Not registered");
        providers[msg.sender].active = _active;
    }
    
    /**
     * @notice 更新提供商可靠性
     */
    function updateProviderReliability(
        address _provider,
        uint256 _reliability
    ) external {
        require(msg.sender == admin || msg.sender == governance, "Not authorized");
        require(providers[_provider].active, "Provider not active");
        
        providers[_provider].reliability = _reliability;
        
        emit ProviderUpdated(_provider, _reliability);
    }
    
    // ============ 查询函数 ============
    
    /**
     * @notice 获取任务信息
     */
    function getTaskInfo(uint256 _taskId) external view returns (
        address creator,
        TaskType taskType,
        uint256 reward,
        uint256 deadline,
        TaskStatus status,
        address acceptedProvider
    ) {
        require(_taskId < taskCount, "Invalid task ID");
        Task memory task = tasks[_taskId];
        return (
            task.creator,
            task.taskType,
            task.reward,
            task.deadline,
            task.status,
            task.acceptedProvider
        );
    }
    
    /**
     * @notice 获取任务结果
     */
    function getTaskResult(uint256 _taskId) external view returns (
        address provider,
        bytes32 resultHash,
        uint256 submittedAt,
        bool accepted,
        uint256 finalReward
    ) {
        TaskResult memory result = results[_taskId];
        return (
            result.provider,
            result.resultHash,
            result.submittedAt,
            result.accepted,
            result.finalReward
        );
    }
    
    /**
     * @notice 获取提供商信息
     */
    function getProviderInfo(address _provider) external view returns (
        string memory name,
        SourceType sourceType,
        uint256 reliability,
        uint256 totalTasks,
        uint256 successfulTasks,
        bool active
    ) {
        ComputeProvider memory provider = providers[_provider];
        return (
            provider.name,
            provider.sourceType,
            provider.reliability,
            provider.totalTasks,
            provider.successfulTasks,
            provider.active
        );
    }
    
    /**
     * @notice 获取用户任务列表
     */
    function getUserTasks(address _user) external view returns (uint256[] memory) {
        return userTasks[_user];
    }
    
    /**
     * @notice 获取所有提供商
     */
    function getAllProviders() external view returns (address[] memory) {
        return providerList;
    }
    
    /**
     * @notice 根据类型获取待处理任务
     */
    function getPendingTasksByType(TaskType _type) external view returns (uint256[] memory) {
        uint256 count = 0;
        for (uint256 i = 0; i < taskCount; i++) {
            if (tasks[i].status == TaskStatus.Pending && tasks[i].taskType == _type) {
                count++;
            }
        }
        
        uint256[] memory result = new uint256[](count);
        uint256 index = 0;
        for (uint256 i = 0; i < taskCount; i++) {
            if (tasks[i].status == TaskStatus.Pending && tasks[i].taskType == _type) {
                result[index++] = i;
            }
        }
        
        return result;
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
    
    function setPaymentToken(address _token) external {
        require(msg.sender == admin, "Not admin");
        paymentToken = _token;
    }
}
