// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title XULBridge - Cross-Chain Bridge
/// @notice Bridge contract for transferring assets across chains

contract XULBridge {
    address public admin;
    address public governance;
    
    // Supported chains
    mapping(uint256 => bool) public supportedChains;
    
    // Pending transfers
    struct Transfer {
        address sender;
        address recipient;
        address token;
        uint256 amount;
        uint256 destChain;
        uint256 nonce;
        bool executed;
    }
    
    mapping(bytes32 => Transfer) public transfers;
    mapping(bytes32 => bool) public processedHashes;
    
    // Relayers
    mapping(address => bool) public relayers;
    uint256 public requiredSignatures;
    
    event BridgeInitialized(address indexed admin);
    event ChainAdded(uint256 indexed chainId);
    event BridgeTransfer(
        address indexed sender,
        address indexed recipient,
        address token,
        uint256 amount,
        uint256 destChain,
        bytes32 indexed transferId
    );
    event BridgeTransferCompleted(
        address indexed recipient,
        address token,
        uint256 amount,
        bytes32 indexed transferId
    );
    event RelayerAdded(address indexed relayer);
    event RelayerRemoved(address indexed relayer);
    
    constructor() {
        admin = msg.sender;
        emit BridgeInitialized(msg.sender);
    }
    
    /// @notice Add supported chain
    /// @param _chainId Chain ID
    function addChain(uint256 _chainId) external {
        require(msg.sender == admin || msg.sender == governance, "Not authorized");
        supportedChains[_chainId] = true;
        emit ChainAdded(_chainId);
    }
    
    /// @notice Initiate bridge transfer
    /// @param _recipient Recipient address on destination chain
    /// @param _token Token address (address(0) for native coin)
    /// @param _amount Amount to transfer
    /// @param _destChain Destination chain ID
    function bridgeTransfer(
        address _recipient,
        address _token,
        uint256 _amount,
        uint256 _destChain
    ) external payable returns (bytes32 transferId) {
        require(supportedChains[_destChain], "Chain not supported");
        
        // Transfer token to contract
        if (_token == address(0)) {
            require(msg.value >= _amount, "Insufficient value");
        }
        
        transferId = keccak256(abi.encodePacked(
            msg.sender,
            _recipient,
            _token,
            _amount,
            _destChain,
            block.timestamp
        ));
        
        transfers[transferId] = Transfer({
            sender: msg.sender,
            recipient: _recipient,
            token: _token,
            amount: _amount,
            destChain: _destChain,
            nonce: block.timestamp,
            executed: false
        });
        
        emit BridgeTransfer(msg.sender, _recipient, _token, _amount, _destChain, transferId);
    }
    
    /// @notice Complete bridge transfer (called by relayers)
    /// @param _transferId Transfer ID
    /// @param _signature Relayer signature
    function completeTransfer(bytes32 _transferId, bytes memory _signature) external {
        require(relayers[msg.sender], "Not relayer");
        require(!processedHashes[_transferId], "Already processed");
        
        Transfer storage transfer = transfers[_transferId];
        require(!transfer.executed, "Already executed");
        
        processedHashes[_transferId] = true;
        transfer.executed = true;
        
        // Transfer to recipient (simplified)
        if (transfer.token == address(0)) {
            (bool success, ) = payable(transfer.recipient).call{value: transfer.amount}("");
            require(success, "Transfer failed");
        }
        
        emit BridgeTransferCompleted(transfer.recipient, transfer.token, transfer.amount, _transferId);
    }
    
    /// @notice Add relayer
    /// @param _relayer Relayer address
    function addRelayer(address _relayer) external {
        require(msg.sender == admin || msg.sender == governance, "Not authorized");
        relayers[_relayer] = true;
        emit RelayerAdded(_relayer);
    }
    
    /// @notice Remove relayer
    /// @param _relayer Relayer address
    function removeRelayer(address _relayer) external {
        require(msg.sender == admin || msg.sender == governance, "Not authorized");
        relayers[_relayer] = false;
        emit RelayerRemoved(_relayer);
    }
    
    /// @notice Set governance contract
    /// @param _governance Governance address
    function setGovernance(address _governance) external {
        require(msg.sender == admin, "Not admin");
        governance = _governance;
    }
    
    /// @notice Get transfer info
    /// @param _transferId Transfer ID
    /// @return Transfer details
    function getTransfer(bytes32 _transferId) external view returns (
        address sender,
        address recipient,
        address token,
        uint256 amount,
        uint256 destChain,
        bool executed
    ) {
        Transfer storage t = transfers[_transferId];
        return (t.sender, t.recipient, t.token, t.amount, t.destChain, t.executed);
    }
}
