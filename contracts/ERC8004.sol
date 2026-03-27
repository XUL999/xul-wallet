// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title ERC-8004 DID Registry
/// @notice XUL Chain DID (Decentralized Identity) implementation based on ERC-725/8004
/// @dev Standard interface for on-chain identity management

contract DIDRegistry {
    // Identity owner
    mapping(bytes32 => address) public owners;
    
    // DID Document content
    mapping(bytes32 => mapping(bytes32 => bytes)) public documents;
    
    // Delegates (authorized addresses)
    mapping(bytes32 => mapping(address => uint256)) public delegates;
    
    // Events
    event DIDCreated(bytes32 indexed did, address owner);
    event DIDOwnerChanged(bytes32 indexed did, address newOwner);
    event DIDAttributeSet(bytes32 indexed did, bytes32 key, bytes value);
    event DIDDelegateAdded(bytes32 indexed did, address delegate, uint256 validUntil);
    event DIDDelegateRemoved(bytes32 indexed did, address delegate);
    
    /// @notice Create a new DID
    /// @param _did Unique identifier
    function createDID(bytes32 _did) external {
        require(owners[_did] == address(0), "DID exists");
        owners[_did] = msg.sender;
        emit DIDCreated(_did, msg.sender);
    }
    
    /// @notice Create DID with initial attributes
    /// @param _did Unique identifier
    /// @param _publicKey Initial public key
    /// @param _serviceEndpoint Service endpoint URL
    function createDIDWithAttributes(
        bytes32 _did,
        bytes32 _publicKey,
        bytes memory _serviceEndpoint
    ) external {
        require(owners[_did] == address(0), "DID exists");
        owners[_did] = msg.sender;
        
        documents[_did][_publicKey] = bytes("1");
        documents[_did][keccak256("serviceEndpoint")] = _serviceEndpoint;
        
        emit DIDCreated(_did, msg.sender);
        emit DIDAttributeSet(_did, _publicKey, bytes("1"));
    }
    
    /// @notice Change DID owner
    /// @param _did DID identifier
    /// @param _newOwner New owner address
    function changeOwner(bytes32 _did, address _newOwner) external {
        require(owners[_did] == msg.sender, "Not owner");
        owners[_did] = _newOwner;
        emit DIDOwnerChanged(_did, _newOwner);
    }
    
    /// @notice Set attribute in DID document
    /// @param _did DID identifier
    /// @param _key Attribute key
    /// @param _value Attribute value
    function setAttribute(bytes32 _did, bytes32 _key, bytes memory _value) external {
        require(owners[_did] == msg.sender, "Not owner");
        documents[_did][_key] = _value;
        emit DIDAttributeSet(_did, _key, _value);
    }
    
    /// @notice Set delegate authorized to act on behalf
    /// @param _did DID identifier
    /// @param _delegate Delegate address
    /// @param _validUntil Expiration timestamp
    function addDelegate(bytes32 _did, address _delegate, uint256 _validUntil) external {
        require(owners[_did] == msg.sender, "Not owner");
        delegates[_did][_delegate] = _validUntil;
        emit DIDDelegateAdded(_did, _delegate, _validUntil);
    }
    
    /// @notice Remove delegate
    /// @param _did DID identifier
    /// @param _delegate Delegate address
    function removeDelegate(bytes32 _did, address _delegate) external {
        require(owners[_did] == msg.sender, "Not owner");
        delete delegates[_did][_delegate];
        emit DIDDelegateRemoved(_did, _delegate);
    }
    
    /// @notice Check if delegate is valid
    /// @param _did DID identifier
    /// @param _delegate Delegate address
    /// @return bool True if delegate is valid
    function validDelegate(bytes32 _did, address _delegate) external view returns (bool) {
        return delegates[_did][_delegate] > block.timestamp;
    }
    
    /// @notice Get attribute from DID document
    /// @param _did DID identifier
    /// @param _key Attribute key
    /// @return bytes Attribute value
    function getAttribute(bytes32 _did, bytes32 _key) external view returns (bytes memory) {
        return documents[_did][_key];
    }
    
    /// @notice Get DID owner
    /// @param _did DID identifier
    /// @return address Owner address
    function getDIDOwner(bytes32 _did) external view returns (address) {
        return owners[_did];
    }
    
    /// @notice Resolve DID (returns owner as identity verification)
    /// @param _did DID identifier
    /// @return address Owner address
    function resolveDID(bytes32 _did) external view returns (address) {
        return owners[_did];
    }
}
