// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import { MerkleAirdrop, IERC20 } from "../src/MerkleAirdrop.sol";
import { Script } from "forge-std/Script.sol";
import { BagelToken } from "../src/BagelToken.sol";
import { console } from "forge-std/console.sol";

/**
 * @title DeployMerkleAirdrop
 * @author Mohamed Kamal
 * @notice This script handles the deployment of the MerkleAirdrop and BagelToken contracts.
 * @dev It also mints a predefined amount of BagelTokens and transfers them to the deployed MerkleAirdrop contract,
 * preparing it for token distribution.
 */
contract DeployMerkleAirdrop is Script {
    /*//////////////////////////////////////////////////////////////
                             CONSTANTS
    //////////////////////////////////////////////////////////////*/
    // The Merkle root, representing the cryptographic hash of the entire whitelist.
    bytes32 public ROOT = 0xaa5d581231e596618465a56aa0f5870ba6e20785fe436d5bfb82b08662ccc7c4;
    // The total amount of Bagel tokens to transfer to the airdrop contract.
    // This example is for 4 users, each receiving 25 Bagel tokens (25 * 1e18 for 18 decimals).
    uint256 public AMOUNT_TO_TRANSFER = 4 * (25 * 1e18);

    /*//////////////////////////////////////////////////////////////
                            FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Deploys the MerkleAirdrop and BagelToken contracts, and funds the airdrop contract.
     * @dev This function performs the following steps:
     * 1. Deploys a new `BagelToken` instance.
     * 2. Deploys a new `MerkleAirdrop` instance, initialized with the Merkle `ROOT` and the `BagelToken` address.
     * 3. Mints the `AMOUNT_TO_TRANSFER` BagelTokens to the `BagelToken` contract's owner.
     * 4. Transfers these minted BagelTokens from the owner to the deployed `MerkleAirdrop` contract.
     * @return airdrop The deployed `MerkleAirdrop` contract instance.
     * @return bagelToken The deployed `BagelToken` contract instance.
     */
    function deployMerkleAirdrop() public returns (MerkleAirdrop, BagelToken) {
        // Start broadcasting transactions from the configured deployer account.
        vm.startBroadcast();

        // Deploy the BagelToken contract.
        BagelToken bagelToken = new BagelToken();
        // Deploy the MerkleAirdrop contract, passing the Merkle root and the BagelToken's address.
        MerkleAirdrop airdrop = new MerkleAirdrop(ROOT, IERC20(bagelToken));

        // Mint the total amount of tokens intended for the airdrop to the BagelToken contract's owner.
        bagelToken.mint(bagelToken.owner(), AMOUNT_TO_TRANSFER);
        // Transfer the minted Bagel tokens from the owner to the deployed MerkleAirdrop contract.
        // This funds the airdrop contract with the tokens it will distribute.
        IERC20(bagelToken).transfer(address(airdrop), AMOUNT_TO_TRANSFER);

        // Stop broadcasting transactions.
        vm.stopBroadcast();

        // Return the deployed airdrop and token contract instances.
        return (airdrop, bagelToken);
    }

    /**
     * @notice The main function to run this deployment script.
     * @dev It simply calls the `deployMerkleAirdrop` helper function.
     * @return airdrop The deployed `MerkleAirdrop` contract instance.
     * @return bagelToken The deployed `BagelToken` contract instance.
     */
    function run() external returns (MerkleAirdrop, BagelToken) {
        return deployMerkleAirdrop();
    }
}
