// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import "@openzeppelin/contracts/proxy/transparent/ProxyAdmin.sol";
import "@openzeppelin/contracts/proxy/transparent/TransparentUpgradeableProxy.sol";

/**
 * @title XULProxyDeployer
 * @dev 简化版代理部署器
 * @notice 一键部署完整代理系统
 */
contract XULProxyDeployer {
    address public proxyAdmin;
    address public stakingVault;
    address public governance;
    address public treasury;
    
    event Deployed(
        address indexed admin,
        address stakingVault,
        address governance,
        address treasury
    );
    
    function deploy(
        address implementationStakingVault,
        address implementationGovernance,
        address implementationTreasury,
        bytes memory initStakingVault,
        bytes memory initGovernance,
        bytes memory initTreasury
    ) external returns (address, address, address, address) {
        // 1. 部署 ProxyAdmin
        ProxyAdmin admin = new ProxyAdmin();
        proxyAdmin = address(admin);
        
        // 2. 部署 StakingVault 代理
        TransparentUpgradeableProxy stakingProxy = new TransparentUpgradeableProxy(
            implementationStakingVault,
            proxyAdmin,
            initStakingVault
        );
        stakingVault = address(stakingProxy);
        
        // 3. 部署 Governance 代理
        TransparentUpgradeableProxy governanceProxy = new TransparentUpgradeableProxy(
            implementationGovernance,
            proxyAdmin,
            initGovernance
        );
        governance = address(governanceProxy);
        
        // 4. 部署 Treasury 代理
        TransparentUpgradeableProxy treasuryProxy = new TransparentUpgradeableProxy(
            implementationTreasury,
            proxyAdmin,
            initTreasury
        );
        treasury = address(treasuryProxy);
        
        emit Deployed(proxyAdmin, stakingVault, governance, treasury);
        
        return (proxyAdmin, stakingVault, governance, treasury);
    }
}
