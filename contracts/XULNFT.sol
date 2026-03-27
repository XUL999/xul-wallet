// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title XULNFT - NFT Token (ERC-721)
/// @notice NFT collection for XUL Chain ecosystem

contract XULNFT {
    string public name;
    string public symbol;
    uint256 public totalSupply;
    
    mapping(uint256 => address) public ownerOf;
    mapping(address => uint256) public balanceOf;
    mapping(uint256 => string) public tokenURI;
    mapping(uint256 => address) public approved;
    mapping(address => mapping(address => bool)) public operatorApproval;
    
    event Transfer(address indexed from, address indexed to, uint256 indexed tokenId);
    event Approval(address indexed owner, address indexed approved, uint256 indexed tokenId);
    event ApprovalForAll(address indexed owner, address indexed operator, bool approved);
    
    constructor(string memory _name, string memory _symbol) {
        name = _name;
        symbol = _symbol;
    }
    
    /// @notice Mint new NFT
    /// @param _to Recipient address
    /// @param _tokenId Unique token ID
    /// @param _uri Metadata URI
    function mint(address _to, uint256 _tokenId, string memory _uri) external {
        require(ownerOf[_tokenId] == address(0), "Token exists");
        
        ownerOf[_tokenId] = _to;
        balanceOf[_to]++;
        totalSupply++;
        tokenURI[_tokenId] = _uri;
        
        emit Transfer(address(0), _to, _tokenId);
    }
    
    /// @notice Batch mint NFTs
    /// @param _to Recipient address
    /// @param _tokenIds Array of token IDs
    /// @param _uris Array of metadata URIs
    function batchMint(address _to, uint256[] memory _tokenIds, string[] memory _uris) external {
        require(_tokenIds.length == _uris.length, "Length mismatch");
        
        for (uint256 i = 0; i < _tokenIds.length; i++) {
            require(ownerOf[_tokenIds[i]] == address(0), "Token exists");
            
            ownerOf[_tokenIds[i]] = _to;
            tokenURI[_tokenIds[i]] = _uris[i];
            emit Transfer(address(0), _to, _tokenIds[i]);
        }
        
        balanceOf[_to] += _tokenIds.length;
        totalSupply += _tokenIds.length;
    }
    
    /// @notice Transfer NFT
    /// @param _from Current owner
    /// @param _to New owner
    /// @param _tokenId Token ID
    function transferFrom(address _from, address _to, uint256 _tokenId) external {
        require(ownerOf[_tokenId] == _from, "Not owner");
        require(msg.sender == _from || approved[_tokenId] == msg.sender, "Not authorized");
        
        ownerOf[_tokenId] = _to;
        balanceOf[_from]--;
        balanceOf[_to]++;
        delete approved[_tokenId];
        
        emit Transfer(_from, _to, _tokenId);
    }
    
    /// @notice Approve address for single NFT
    /// @param _approved Address to approve
    /// @param _tokenId Token ID
    function approve(address _approved, uint256 _tokenId) external {
        require(ownerOf[_tokenId] == msg.sender, "Not owner");
        approved[_tokenId] = _approved;
        emit Approval(msg.sender, _approved, _tokenId);
    }
    
    /// @notice Approve operator for all NFTs
    /// @param _operator Address to approve
    /// @param _approved Approve or revoke
    function setApprovalForAll(address _operator, bool _approved) external {
        operatorApproval[msg.sender][_operator] = _approved;
        emit ApprovalForAll(msg.sender, _operator, _approved);
    }
    
    /// @notice Get token URI
    /// @param _tokenId Token ID
    /// @return string Metadata URI
    function tokenURI(uint256 _tokenId) public view returns (string memory) {
        require(ownerOf[_tokenId] != address(0), "Token not exist");
        return tokenURI[_tokenId];
    }
    
    /// @notice Get owner of token
    /// @param _tokenId Token ID
    /// @return address Owner address
    function ownerOf(uint256 _tokenId) external view returns (address) {
        return ownerOf[_tokenId];
    }
}
