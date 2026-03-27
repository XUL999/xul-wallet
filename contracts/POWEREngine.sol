// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

// XUL Wallet - POWER Engine Contract
// Deploy this first, then deploy other contracts with its address

contract POWEREngine {
    // ============ State Variables ============
    address public admin;
    uint256 public mintRate = 1000;  // 1 XUL = 1000 POWER
    uint256 public burnShare = 2000;  // 20%
    address public burnAddress = 0x000000000000000000000000000000000000dEaD;
    address public feeRecipient;
    address public governance;
    
    // ============ Events ============
    event POWERMinted(address indexed user, uint256 xulBurned, uint256 powerMinted);
    event MintRateUpdated(uint256 newRate);
    event FeeRecipientUpdated(address indexed newRecipient);
    
    // ============ Constructor ============
    constructor() {
        admin = msg.sender;
        feeRecipient = msg.sender;
    }
    
    // ============ Core Functions ============
    
    /// @notice Mint POWER by burning XUL
    /// @param _xulAmount Amount of XUL to burn (in wei)
    /// @return powerAmount Amount of POWER minted
    function mintPOWER(uint256 _xulAmount) external payable returns (uint256 powerAmount) {
        require(_xulAmount >= 1e18, "Minimum 1 XUL");
        require(msg.value == _xulAmount, "XUL amount mismatch");
        
        // Calculate POWER amount
        powerAmount = (_xulAmount * mintRate) / 1e18;
        
        // Burn XUL by sending to dead address
        (bool success, ) = payable(burnAddress).call{value: _xulAmount}("");
        require(success, "Burn transfer failed");
        
        emit POWERMinted(msg.sender, _xulAmount, powerAmount);
        return powerAmount;
    }
    
    // ============ Admin Functions ============
    
    /// @notice Update mint rate (governance or admin only)
    function setMintRate(uint256 _newRate) external {
        require(msg.sender == admin || msg.sender == governance, "Not authorized");
        mintRate = _newRate;
        emit MintRateUpdated(_newRate);
    }
    
    /// @notice Update fee recipient
    function setFeeRecipient(address _recipient) external {
        require(msg.sender == admin, "Not admin");
        require(_recipient != address(0), "Zero address");
        feeRecipient = _recipient;
        emit FeeRecipientUpdated(_recipient);
    }
    
    /// @notice Set governance contract
    function setGovernance(address _governance) external {
        require(msg.sender == admin, "Not admin");
        governance = _governance;
    }
    
    /// @notice Update admin (for decentralization)
    function setAdmin(address _newAdmin) external {
        require(msg.sender == admin, "Not admin");
        require(_newAdmin != address(0), "Zero address");
        admin = _newAdmin;
    }
}
