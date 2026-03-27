// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

/**
 * @title DataRegistry
 * @dev 数据资产注册合约 - Phase 4
 * 支持数据注册、SBT铸造、数据授权、收益分润
 */
contract DataRegistry {
    
    // ============ 状态变量 ============
    
    /// @notice 管理员
    address public admin;
    
    /// @notice 治理合约
    address public governance;
    
    /// @notice SBT 代币合约地址
    address public sbtToken;
    
    /// @notice 数据记录数量
    uint256 public dataCount;
    
    /// @notice 数据记录
    mapping(uint256 => DataInfo) public dataRegistry;
    
    /// @notice 数据授权记录
    mapping(uint256 => Authorization) public authorizations;
    uint256 public authCount;
    
    /// @notice 数据所有者
    mapping(address => uint256[]) public userData;
    
    // ============ 数据结构 ============
    
    struct DataInfo {
        address owner;              // 数据所有者
        bytes32 dataHash;         // 数据哈希
        string metadata;           // 元数据（IPFS CID等）
        uint256 dataId;           // 数据ID
        uint256 createdAt;        // 创建时间
        bool exists;              // 是否存在
    }
    
    struct Authorization {
        uint256 dataId;          // 数据ID
        address aiAgent;          // AI代理地址
        address dataOwner;        // 数据所有者
        bytes32 purpose;          // 使用目的
        uint256 rewardPerUse;     // 每次使用奖励
        uint256 useCount;         // 使用次数
        uint256 totalReward;     // 总奖励
        bool active;              // 是否激活
        uint256 createdAt;        // 创建时间
    }
    
    // ============ 事件 ============
    
    event DataRegistered(
        uint256 indexed dataId,
        address indexed owner,
        bytes32 dataHash,
        string metadata
    );
    
    event DataAuthorized(
        uint256 indexed authId,
        uint256 indexed dataId,
        address indexed aiAgent,
        uint256 rewardPerUse
    );
    
    event DataUsed(
        uint256 indexed authId,
        uint256 indexed dataId,
        address indexed aiAgent,
        uint256 reward
    );
    
    event SBTCreated(
        uint256 indexed tokenId,
        address indexed owner,
        uint256 indexed dataId,
        string metadata
    );
    
    // ============ 构造函数 ============
    
    constructor(address _admin) {
        admin = _admin;
    }
    
    // ============ 数据注册 ============
    
    /**
     * @notice 注册新数据
     * @param _dataHash 数据哈希
     * @param _metadata 元数据（IPFS CID等）
     * @return dataId 数据ID
     */
    function registerData(
        bytes32 _dataHash,
        string memory _metadata
    ) external returns (uint256 dataId) {
        require(bytes(_metadata).length > 0, "Metadata required");
        require(_dataHash != bytes32(0), "Invalid hash");
        
        dataId = dataCount++;
        
        dataRegistry[dataId] = DataInfo({
            owner: msg.sender,
            dataHash: _dataHash,
            metadata: _metadata,
            dataId: dataId,
            createdAt: block.timestamp,
            exists: true
        });
        
        userData[msg.sender].push(dataId);
        
        emit DataRegistered(dataId, msg.sender, _dataHash, _metadata);
    }
    
    /**
     * @notice 批量注册数据
     */
    function registerDataBatch(
        bytes32[] memory _dataHashes,
        string[] memory _metadata
    ) external returns (uint256[] memory dataIds) {
        require(_dataHashes.length == _metadata.length, "Length mismatch");
        
        dataIds = new uint256[](_dataHashes.length);
        
        for (uint256 i = 0; i < _dataHashes.length; i++) {
            dataIds[i] = registerData(_dataHashes[i], _metadata[i]);
        }
    }
    
    // ============ 数据授权 ============
    
    /**
     * @notice 授权AI代理使用数据（SBT铸造）
     * @param _dataId 数据ID
     * @param _aiAgent AI代理地址
     * @param _purpose 使用目的
     * @param _rewardPerUse 每次使用奖励
     * @return authId 授权ID
     */
    function authorizeData(
        uint256 _dataId,
        address _aiAgent,
        bytes32 _purpose,
        uint256 _rewardPerUse
    ) external returns (uint256 authId) {
        require(_dataId < dataCount, "Invalid data ID");
        require(dataRegistry[_dataId].exists, "Data not exists");
        require(dataRegistry[_dataId].owner == msg.sender, "Not owner");
        require(_aiAgent != address(0), "Invalid agent");
        
        authId = authCount++;
        
        authorizations[authId] = Authorization({
            dataId: _dataId,
            aiAgent: _aiAgent,
            dataOwner: msg.sender,
            purpose: _purpose,
            rewardPerUse: _rewardPerUse,
            useCount: 0,
            totalReward: 0,
            active: true,
            createdAt: block.timestamp
        });
        
        // 铸造 SBT 给用户
        uint256 tokenId = _mintSBT(
            msg.sender,
            string(abi.encodePacked("Data Ownership - ID:", Strings.toString(_dataId))),
            string(abi.encodePacked(
                '{"dataId":', Strings.toString(_dataId),
                ',"agent":"', Strings.toHex(uint256(uint160(_aiAgent)), 32), '",'
                '"purpose":"', Strings.toHex(uint256(_purpose), 32), '"}'
            ))
        );
        
        emit DataAuthorized(authId, _dataId, _aiAgent, _rewardPerUse);
        emit SBTCreated(tokenId, msg.sender, _dataId, authorizations[authId].purpose);
    }
    
    /**
     * @notice AI代理使用数据并支付奖励
     * @param _authId 授权ID
     */
    function useData(uint256 _authId) external payable {
        require(_authId < authCount, "Invalid auth ID");
        Authorization storage auth = authorizations[_authId];
        require(auth.active, "Auth not active");
        require(auth.aiAgent == msg.sender || msg.sender == admin, "Not authorized");
        
        uint256 reward = auth.rewardPerUse;
        require(msg.value >= reward, "Insufficient payment");
        
        // 支付奖励给数据所有者
        (bool success, ) = payable(auth.dataOwner).call{value: reward}("");
        require(success, "Transfer failed");
        
        auth.useCount++;
        auth.totalReward += reward;
        
        // 如果支付金额大于奖励，返还多余部分
        if (msg.value > reward) {
            (bool refundSuccess, ) = payable(msg.sender).call{value: msg.value - reward}("");
            require(refundSuccess, "Refund failed");
        }
        
        emit DataUsed(_authId, auth.dataId, auth.aiAgent, reward);
    }
    
    /**
     * @notice 领取累积奖励
     * @param _authId 授权ID
     */
    function claimReward(uint256 _authId) external {
        require(_authId < authCount, "Invalid auth ID");
        Authorization storage auth = authorizations[_authId];
        require(auth.dataOwner == msg.sender, "Not owner");
        require(auth.totalReward > 0, "No reward");
        
        uint256 reward = auth.totalReward;
        auth.totalReward = 0;
        
        (bool success, ) = payable(msg.sender).call{value: reward}("");
        require(success, "Transfer failed");
    }
    
    /**
     * @notice 撤销授权
     */
    function revokeAuthorization(uint256 _authId) external {
        require(_authId < authCount, "Invalid auth ID");
        Authorization storage auth = authorizations[_authId];
        require(auth.dataOwner == msg.sender, "Not owner");
        
        auth.active = false;
    }
    
    // ============ 查询函数 ============
    
    /**
     * @notice 获取数据信息
     */
    function getDataInfo(uint256 _dataId) external view returns (
        address owner,
        bytes32 dataHash,
        string memory metadata,
        uint256 createdAt
    ) {
        require(dataRegistry[_dataId].exists, "Data not exists");
        DataInfo memory info = dataRegistry[_dataId];
        return (info.owner, info.dataHash, info.metadata, info.createdAt);
    }
    
    /**
     * @notice 获取用户所有数据
     */
    function getUserData(address _user) external view returns (uint256[] memory) {
        return userData[_user];
    }
    
    /**
     * @notice 获取授权信息
     */
    function getAuthorization(uint256 _authId) external view returns (
        uint256 dataId,
        address aiAgent,
        address dataOwner,
        uint256 rewardPerUse,
        uint256 useCount,
        uint256 totalReward,
        bool active
    ) {
        Authorization memory auth = authorizations[_authId];
        return (
            auth.dataId,
            auth.aiAgent,
            auth.dataOwner,
            auth.rewardPerUse,
            auth.useCount,
            auth.totalReward,
            auth.active
        );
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
    
    function setSBTToken(address _token) external {
        require(msg.sender == admin, "Not admin");
        sbtToken = _token;
    }
    
    // ============ 内部函数 ============
    
    function _mintSBT(
        address _to,
        string memory _name,
        string memory _data
    ) internal virtual returns (uint256) {
        // 预留接口，可集成外部 SBT 合约
        // 这里返回虚拟 tokenId
        return uint256(keccak256(abi.encodePacked(_to, _name, _data, block.timestamp)));
    }
}

// ============ 辅助库 ============

library Strings {
    bytes16 private constant _HEX_SYMBOLS = "0123456789abcdef";
    
    function toString(uint256 value) internal pure returns (string memory) {
        if (value == 0) {
            return "0";
        }
        uint256 temp = value;
        uint256 digits;
        while (temp != 0) {
            digits++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(digits);
        while (value != 0) {
            digits -= 1;
            buffer[digits] = bytes1(uint8(48 + uint256(value % 10)));
            value /= 10;
        }
        return string(buffer);
    }
    
    function toHex(uint256 value, uint256 length) internal pure returns (string memory) {
        bytes memory buffer = new bytes(2 * length + 2);
        buffer[0] = "0";
        buffer[1] = "x";
        for (uint256 i = 2 * length + 1; i > 1; --i) {
            buffer[i] = _HEX_SYMBOLS[value & 0xf];
            value >>= 4;
        }
        return string(buffer);
    }
}
