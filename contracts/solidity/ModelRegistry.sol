// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

/**
 * @title ModelRegistry
 * @dev AI 模型资产注册合约 - Phase 4
 * 支持模型注册、权限管理、收益分润
 */
contract ModelRegistry {
    
    // ============ 状态变量 ============
    
    /// @notice 管理员
    address public admin;
    
    /// @notice 治理合约
    address public governance;
    
    /// @notice 模型记录数量
    uint256 public modelCount;
    
    /// @notice 模型记录
    mapping(uint256 => ModelInfo) public models;
    
    /// @notice 用户模型列表
    mapping(address => uint256[]) public userModels;
    
    /// @notice 模型权限
    mapping(uint256 => mapping(address => Permission)) public permissions;
    
    /// @notice 使用记录
    mapping(uint256 => UsageRecord[]) public usageRecords;
    mapping(uint256 => uint256) public usageCount;
    
    // ============ 数据结构 ============
    
    enum ModelType { Text, Image, Audio, Video, Multimodal, Agent }
    
    struct ModelInfo {
        address owner;              // 模型所有者
        uint256 modelId;          // 模型ID
        bytes32 modelHash;        // 模型哈希
        string metadata;           // 元数据（名称、描述、版本等）
        ModelType modelType;       // 模型类型
        uint256 pricePerCall;     // 每次调用价格
        address paymentToken;    // 支付代币地址
        uint256 totalCalls;       // 总调用次数
        uint256 totalRevenue;     // 总收入
        uint256 createdAt;       // 创建时间
        bool active;             // 是否激活
    }
    
    struct Permission {
        bool canUse;              // 是否可以使用
        uint256 maxCalls;         // 最大调用次数（0=无限）
        uint256 usedCalls;        // 已使用次数
        uint256 expiresAt;        // 过期时间
    }
    
    struct UsageRecord {
        address user;            // 使用者
        uint256 modelId;        // 模型ID
        uint256 calls;          // 调用次数
        uint256 revenue;        // 收入
        uint256 timestamp;      // 时间戳
    }
    
    // ============ 事件 ============
    
    event ModelRegistered(
        uint256 indexed modelId,
        address indexed owner,
        bytes32 modelHash,
        ModelType modelType
    );
    
    event ModelUpdated(
        uint256 indexed modelId,
        bytes32 newHash,
        string newMetadata
    );
    
    event ModelDeactivated(uint256 indexed modelId);
    
    event PermissionGranted(
        uint256 indexed modelId,
        address indexed user,
        uint256 maxCalls
    );
    
    event PermissionRevoked(
        uint256 indexed modelId,
        address indexed user
    );
    
    event ModelCalled(
        uint256 indexed modelId,
        address indexed caller,
        uint256 revenue
    );
    
    // ============ 构造函数 ============
    
    constructor(address _admin) {
        admin = _admin;
    }
    
    // ============ 模型注册 ============
    
    /**
     * @notice 注册新AI模型
     * @param _modelHash 模型哈希
     * @param _metadata 元数据（名称、描述等）
     * @param _modelType 模型类型
     * @param _pricePerCall 每次调用价格
     * @param _paymentToken 支付代币地址（0 = XUL）
     */
    function registerModel(
        bytes32 _modelHash,
        string memory _metadata,
        ModelType _modelType,
        uint256 _pricePerCall,
        address _paymentToken
    ) external returns (uint256 modelId) {
        require(_modelHash != bytes32(0), "Invalid hash");
        require(bytes(_metadata).length > 0, "Metadata required");
        
        modelId = modelCount++;
        
        models[modelId] = ModelInfo({
            owner: msg.sender,
            modelId: modelId,
            modelHash: _modelHash,
            metadata: _metadata,
            modelType: _modelType,
            pricePerCall: _pricePerCall,
            paymentToken: _paymentToken,
            totalCalls: 0,
            totalRevenue: 0,
            createdAt: block.timestamp,
            active: true
        });
        
        userModels[msg.sender].push(modelId);
        
        emit ModelRegistered(modelId, msg.sender, _modelHash, _modelType);
    }
    
    /**
     * @notice 更新模型
     */
    function updateModel(
        uint256 _modelId,
        bytes32 _newHash,
        string memory _newMetadata
    ) external {
        require(_modelId < modelCount, "Invalid model ID");
        require(models[_modelId].owner == msg.sender, "Not owner");
        
        models[_modelId].modelHash = _newHash;
        models[_modelId].metadata = _newMetadata;
        
        emit ModelUpdated(_modelId, _newHash, _newMetadata);
    }
    
    /**
     * @notice 更新模型价格
     */
    function updatePrice(uint256 _modelId, uint256 _newPrice) external {
        require(_modelId < modelCount, "Invalid model ID");
        require(models[_modelId].owner == msg.sender, "Not owner");
        
        models[_modelId].pricePerCall = _newPrice;
    }
    
    /**
     * @notice 停用模型
     */
    function deactivateModel(uint256 _modelId) external {
        require(_modelId < modelCount, "Invalid model ID");
        require(models[_modelId].owner == msg.sender, "Not owner");
        
        models[_modelId].active = false;
        
        emit ModelDeactivated(_modelId);
    }
    
    // ============ 权限管理 ============
    
    /**
     * @notice 授予使用权限
     */
    function grantPermission(
        uint256 _modelId,
        address _user,
        uint256 _maxCalls,
        uint256 _duration
    ) external {
        require(_modelId < modelCount, "Invalid model ID");
        require(models[_modelId].owner == msg.sender, "Not owner");
        require(_user != address(0), "Invalid user");
        
        permissions[_modelId][_user] = Permission({
            canUse: true,
            maxCalls: _maxCalls,
            usedCalls: 0,
            expiresAt: block.timestamp + _duration
        });
        
        emit PermissionGranted(_modelId, _user, _maxCalls);
    }
    
    /**
     * @notice 批量授予权限
     */
    function grantPermissionBatch(
        uint256 _modelId,
        address[] memory _users,
        uint256 _maxCalls,
        uint256 _duration
    ) external {
        for (uint256 i = 0; i < _users.length; i++) {
            grantPermission(_modelId, _users[i], _maxCalls, _duration);
        }
    }
    
    /**
     * @notice 撤销权限
     */
    function revokePermission(uint256 _modelId, address _user) external {
        require(_modelId < modelCount, "Invalid model ID");
        require(models[_modelId].owner == msg.sender, "Not owner");
        
        delete permissions[_modelId][_user];
        
        emit PermissionRevoked(_modelId, _user);
    }
    
    // ============ 模型调用 ============
    
    /**
     * @notice 调用模型（支付）
     * @param _modelId 模型ID
     * @param _calls 调用次数
     */
    function callModel(uint256 _modelId, uint256 _calls) external payable {
        require(_modelId < modelCount, "Invalid model ID");
        ModelInfo storage model = models[_modelId];
        require(model.active, "Model not active");
        
        Permission storage perm = permissions[_modelId][msg.sender];
        
        // 检查权限
        if (model.owner != msg.sender) {
            require(perm.canUse, "No permission");
            require(perm.expiresAt > block.timestamp, "Permission expired");
            
            if (perm.maxCalls > 0) {
                require(perm.usedCalls + _calls <= perm.maxCalls, "Call limit exceeded");
            }
            
            perm.usedCalls += _calls;
        }
        
        uint256 totalRevenue = model.pricePerCall * _calls;
        require(msg.value >= totalRevenue, "Insufficient payment");
        
        // 支付给模型所有者
        (bool success, ) = payable(model.owner).call{value: totalRevenue}("");
        require(success, "Transfer failed");
        
        model.totalCalls += _calls;
        model.totalRevenue += totalRevenue;
        
        // 记录使用
        uint256 recordId = usageCount[_modelId]++;
        usageRecords[_modelId].push(UsageRecord({
            user: msg.sender,
            modelId: _modelId,
            calls: _calls,
            revenue: totalRevenue,
            timestamp: block.timestamp
        }));
        
        emit ModelCalled(_modelId, msg.sender, totalRevenue);
        
        // 返还多余支付
        if (msg.value > totalRevenue) {
            (bool refundSuccess, ) = payable(msg.sender).call{value: msg.value - totalRevenue}("");
            require(refundSuccess, "Refund failed");
        }
    }
    
    /**
     * @notice 免费调用（白名单）
     */
    function callModelFree(uint256 _modelId, uint256 _calls) external {
        require(_modelId < modelCount, "Invalid model ID");
        require(models[_modelId].owner == msg.sender || msg.sender == admin, "Not authorized");
        
        ModelInfo storage model = models[_modelId];
        model.totalCalls += _calls;
        
        uint256 recordId = usageCount[_modelId]++;
        usageRecords[_modelId].push(UsageRecord({
            user: msg.sender,
            modelId: _modelId,
            calls: _calls,
            revenue: 0,
            timestamp: block.timestamp
        }));
        
        emit ModelCalled(_modelId, msg.sender, 0);
    }
    
    // ============ 查询函数 ============
    
    /**
     * @notice 获取模型信息
     */
    function getModelInfo(uint256 _modelId) external view returns (
        address owner,
        bytes32 modelHash,
        string memory metadata,
        ModelType modelType,
        uint256 pricePerCall,
        uint256 totalCalls,
        uint256 totalRevenue,
        bool active
    ) {
        require(_modelId < modelCount, "Invalid model ID");
        ModelInfo memory model = models[_modelId];
        return (
            model.owner,
            model.modelHash,
            model.metadata,
            model.modelType,
            model.pricePerCall,
            model.totalCalls,
            model.totalRevenue,
            model.active
        );
    }
    
    /**
     * @notice 获取用户权限
     */
    function getPermission(uint256 _modelId, address _user) external view returns (
        bool canUse,
        uint256 maxCalls,
        uint256 usedCalls,
        uint256 expiresAt
    ) {
        Permission memory perm = permissions[_modelId][_user];
        return (perm.canUse, perm.maxCalls, perm.usedCalls, perm.expiresAt);
    }
    
    /**
     * @notice 获取用户所有模型
     */
    function getUserModels(address _user) external view returns (uint256[] memory) {
        return userModels[_user];
    }
    
    /**
     * @notice 获取模型使用记录
     */
    function getUsageRecords(uint256 _modelId) external view returns (UsageRecord[] memory) {
        return usageRecords[_modelId];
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
