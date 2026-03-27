// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

/**
 * @title AIOracle
 * @dev 去中心化 AI 预言机网络 - Phase 5
 * 支持 AI 结果获取、验证和交叉比对
 */
contract AIOracle {
    
    // ============ 状态变量 ============
    
    /// @notice 管理员
    address public admin;
    
    /// @notice 治理合约
    address public governance;
    
    /// @notice ZKML 处理器地址
    address public zkmlProcessor;
    
    /// @notice 请求数量
    uint256 public requestCount;
    
    /// @notice AI 服务提供商列表
    mapping(address => AIProvider) public providers;
    address[] public providerList;
    
    /// @notice 请求记录
    mapping(bytes32 => AIRequest) public requests;
    
    /// @notice 结果记录
    mapping(bytes32 => ResultRecord) public results;
    
    // ============ 数据结构 ============
    
    enum RequestStatus { 
        Pending, 
        Processing, 
        Completed, 
        Failed, 
        Expired 
    }
    
    struct AIProvider {
        address addr;              // 提供商地址
        string name;              // 提供商名称
        string endpoint;           // API 端点
        uint256 reliability;      // 可靠性评分 (0-100)
        uint256 totalRequests;    // 总请求数
        uint256 successfulRequests; // 成功请求数
        bool active;             // 是否活跃
        uint256 registeredAt;    // 注册时间
    }
    
    struct AIRequest {
        address requester;           // 请求者
        string prompt;             // 输入提示
        bytes32 resultHash;       // 结果哈希
        RequestStatus status;     // 状态
        address selectedProvider;  // 选择的提供商
        uint256 payment;         // 支付金额
        uint256 createdAt;       // 创建时间
        uint256 expiresAt;       // 过期时间
    }
    
    struct ResultRecord {
        bytes32 requestHash;      // 请求哈希
        address provider;         // 提供商
        bytes resultData;       // 结果数据
        bytes32 resultHash;      // 结果哈希
        uint256 verificationVotes; // 验证投票
        uint256 crossCheckVotes;  // 交叉验证投票
        bool verified;           // 是否验证通过
        uint256 submittedAt;    // 提交时间
    }
    
    // ============ 事件 ============
    
    event ProviderRegistered(
        address indexed provider,
        string name,
        string endpoint
    );
    
    event ProviderUpdated(
        address indexed provider,
        uint256 newReliability
    );
    
    event AIRequestCreated(
        bytes32 indexed requestHash,
        address indexed requester,
        string prompt
    );
    
    event AIResultSubmitted(
        bytes32 indexed requestHash,
        address indexed provider,
        bytes32 resultHash
    );
    
    event AIResultVerified(
        bytes32 indexed requestHash,
        uint256 verificationVotes
    );
    
    event CrossValidationCompleted(
        bytes32 indexed requestHash,
        bool matched,
        uint256 confidence
    );
    
    // ============ 构造函数 ============
    
    constructor(address _admin) {
        admin = _admin;
    }
    
    // ============ 提供商管理 ============
    
    /**
     * @notice 注册 AI 服务提供商
     */
    function registerProvider(
        string memory _name,
        string memory _endpoint
    ) external returns (bool) {
        require(bytes(_name).length > 0, "Name required");
        require(bytes(_endpoint).length > 0, "Endpoint required");
        
        AIProvider storage provider = providers[msg.sender];
        require(!provider.active, "Already registered");
        
        provider.addr = msg.sender;
        provider.name = _name;
        provider.endpoint = _endpoint;
        provider.reliability = 50; // 初始可靠性 50%
        provider.totalRequests = 0;
        provider.successfulRequests = 0;
        provider.active = true;
        provider.registeredAt = block.timestamp;
        
        providerList.push(msg.sender);
        
        emit ProviderRegistered(msg.sender, _name, _endpoint);
        return true;
    }
    
    /**
     * @notice 更新提供商信息
     */
    function updateProvider(
        string memory _name,
        string memory _endpoint
    ) external {
        require(providers[msg.sender].active, "Not registered");
        
        providers[msg.sender].name = _name;
        providers[msg.sender].endpoint = _endpoint;
    }
    
    /**
     * @notice 更新可靠性评分
     */
    function updateReliability(
        address _provider,
        uint256 _newReliability
    ) external {
        require(msg.sender == admin || msg.sender == governance, "Not authorized");
        require(providers[_provider].active, "Provider not active");
        
        providers[_provider].reliability = _newReliability;
        
        emit ProviderUpdated(_provider, _newReliability);
    }
    
    // ============ AI 请求 ============
    
    /**
     * @notice 创建 AI 请求
     * @param _prompt 输入提示
     * @param _selectedProvider 选择的提供商（0=任意）
     * @param _timeout 超时时间（秒）
     */
    function createRequest(
        string memory _prompt,
        address _selectedProvider,
        uint256 _timeout
    ) external payable returns (bytes32 requestHash) {
        require(bytes(_prompt).length > 0, "Prompt required");
        require(msg.value >= 0.01 ether, "Minimum payment required");
        
        requestHash = keccak256(abi.encodePacked(
            msg.sender,
            _prompt,
            block.timestamp,
            block.number
        ));
        
        requests[requestHash] = AIRequest({
            requester: msg.sender,
            prompt: _prompt,
            resultHash: bytes32(0),
            status: RequestStatus.Pending,
            selectedProvider: _selectedProvider,
            payment: msg.value,
            createdAt: block.timestamp,
            expiresAt: block.timestamp + _timeout
        });
        
        requestCount++;
        
        emit AIRequestCreated(requestHash, msg.sender, _prompt);
    }
    
    /**
     * @notice 提交 AI 结果（由提供商调用）
     */
    function submitResult(
        bytes32 _requestHash,
        bytes memory _resultData
    ) external {
        require(requests[_requestHash].status == RequestStatus.Pending, "Not pending");
        require(providers[msg.sender].active, "Not a provider");
        
        bytes32 resultHash = keccak256(abi.encodePacked(_resultData, block.timestamp));
        
        requests[_requestHash].resultHash = resultHash;
        requests[_requestHash].status = RequestStatus.Processing;
        requests[_requestHash].selectedProvider = msg.sender;
        
        providers[msg.sender].totalRequests++;
        
        results[resultHash] = ResultRecord({
            requestHash: _requestHash,
            provider: msg.sender,
            resultData: _resultData,
            resultHash: resultHash,
            verificationVotes: 0,
            crossCheckVotes: 0,
            verified: false,
            submittedAt: block.timestamp
        });
        
        emit AIResultSubmitted(_requestHash, msg.sender, resultHash);
    }
    
    /**
     * @notice 验证结果
     */
    function verifyResult(
        bytes32 _resultHash,
        bool _isValid
    ) external {
        require(msg.sender == admin || msg.sender == governance || msg.sender == zkmlProcessor, "Not authorized");
        
        ResultRecord storage result = results[_resultHash];
        require(result.submittedAt > 0, "Result not found");
        
        result.verificationVotes++;
        
        if (result.verificationVotes >= 2) {
            result.verified = _isValid;
            
            // 更新请求状态
            AIRequest storage request = requests[result.requestHash];
            if (_isValid) {
                request.status = RequestStatus.Completed;
                providers[result.provider].successfulRequests++;
            } else {
                request.status = RequestStatus.Failed;
            }
            
            // 更新提供商可靠性
            _updateProviderReliability(result.provider);
            
            emit AIResultVerified(result.requestHash, result.verificationVotes);
        }
    }
    
    /**
     * @notice 交叉验证（与 ZKML 结果比对）
     */
    function crossValidate(
        bytes32 _resultHash,
        bytes32 _zkmlResultHash
    ) external {
        require(msg.sender == admin || msg.sender == governance, "Not authorized");
        
        ResultRecord storage result = results[_resultHash];
        require(result.submittedAt > 0, "Result not found");
        
        // 获取 ZKML 结果
        // 这里简化处理，实际需要调用 ZKML 合约
        
        result.crossCheckVotes++;
        
        if (result.crossCheckVotes >= 1) {
            bool matched = result.resultHash == _zkmlResultHash;
            uint256 confidence = matched ? 100 : 0;
            
            emit CrossValidationCompleted(result.requestHash, matched, confidence);
        }
    }
    
    /**
     * @notice 认领结果（请求者）
     */
    function claimResult(bytes32 _requestHash) external {
        AIRequest storage request = requests[_requestHash];
        require(request.requester == msg.sender, "Not requester");
        require(request.status == RequestStatus.Completed, "Not completed");
        
        // 支付提供商
        if (request.payment > 0 && request.selectedProvider != address(0)) {
            (bool success, ) = payable(request.selectedProvider).call{value: request.payment}("");
            if (!success) {
                // 如果支付失败，退还请求者
                (bool refund, ) = payable(msg.sender).call{value: request.payment}("");
                require(refund, "Refund failed");
            }
        }
        
        request.status = RequestStatus.Expired; // 防止重复认领
    }
    
    // ============ 查询函数 ============
    
    /**
     * @notice 获取请求信息
     */
    function getRequestInfo(bytes32 _requestHash) external view returns (
        address requester,
        string memory prompt,
        RequestStatus status,
        address selectedProvider,
        uint256 payment,
        uint256 createdAt
    ) {
        AIRequest memory request = requests[_requestHash];
        return (
            request.requester,
            request.prompt,
            request.status,
            request.selectedProvider,
            request.payment,
            request.createdAt
        );
    }
    
    /**
     * @notice 获取提供商信息
     */
    function getProviderInfo(address _provider) external view returns (
        string memory name,
        string memory endpoint,
        uint256 reliability,
        uint256 totalRequests,
        uint256 successfulRequests,
        bool active
    ) {
        AIProvider memory provider = providers[_provider];
        return (
            provider.name,
            provider.endpoint,
            provider.reliability,
            provider.totalRequests,
            provider.successfulRequests,
            provider.active
        );
    }
    
    /**
     * @notice 获取结果信息
     */
    function getResultInfo(bytes32 _resultHash) external view returns (
        bytes32 requestHash,
        address provider,
        uint256 verificationVotes,
        bool verified
    ) {
        ResultRecord memory result = results[_resultHash];
        return (
            result.requestHash,
            result.provider,
            result.verificationVotes,
            result.verified
        );
    }
    
    /**
     * @notice 获取所有提供商
     */
    function getAllProviders() external view returns (address[] memory) {
        return providerList;
    }
    
    // ============ 内部函数 ============
    
    function _updateProviderReliability(address _provider) internal {
        AIProvider storage provider = providers[_provider];
        if (provider.totalRequests > 0) {
            uint256 successRate = (provider.successfulRequests * 100) / provider.totalRequests;
            provider.reliability = (provider.reliability + successRate) / 2;
        }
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
    
    function setZKMLProcessor(address _zkml) external {
        require(msg.sender == admin, "Not admin");
        zkmlProcessor = _zkml;
    }
}
