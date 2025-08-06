// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import { Script } from "forge-std/Script.sol";
import { DevOpsTools } from "foundry-devops/src/DevOpsTools.sol";
import { MerkleAirdrop } from "../src/MerkleAirdrop.sol";
import { console } from "forge-std/console.sol";

/**
 * @title ClaimAirdrop
 * @author Mohamed Kamal
 * @notice This script facilitates claiming tokens from a deployed MerkleAirdrop contract.
 * @dev It provides the necessary Merkle proof, address, and amount to claim tokens,
 * and handles the signature splitting required for the claim function.
 */
contract ClaimAirdrop is Script {
    /*//////////////////////////////////////////////////////////////
                             CONSTANTS
    //////////////////////////////////////////////////////////////*/
    // The address of the user who will claim the airdrop.
    address private constant CLAIMING_ADDRESS = 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266;
    // The amount of tokens this specific user is eligible to collect (25 * 1e18 for 18 decimals).
    uint256 private constant AMOUNT_TO_COLLECT = (25 * 1e18);

    // Merkle proof components for the CLAIMING_ADDRESS and AMOUNT_TO_COLLECT.
    // These bytes32 values are hashes that, when combined with the Merkle root, prove eligibility.
    bytes32 private constant PROOF_ONE = 0xd1445c931158119b00449ffcac3c947d028c0c359c34a6646d95962b3b55c6ad;
    bytes32 private constant PROOF_TWO = 0xe5ebd1e1b5a5478a944ecab36a9a954ac3b6b8216875f6524caa7a1d87096576;
    // The full Merkle proof array.
    bytes32[] private proof = [PROOF_ONE, PROOF_TWO];

    // The signature from the MerkleAirdrop contract owner, used for a signed claim.
    // NOTE: This signature will change every time the airdrop contract is redeployed!
    bytes private SIGNATURE =
        hex"fbd2270e6f23fb5fe9248480c0f4be8a4e9bd77c3ad0b1333cc60b5debc511602a2a06c24085d8d7c038bad84edc53664c8ce0346caeaa3570afec0e61144dc11c";

    /*//////////////////////////////////////////////////////////////
                                ERRORS
    //////////////////////////////////////////////////////////////*/
    // Custom error for when the provided signature has an invalid length.
    error ClaimAirdropScript__InvalidSignatureLength();

    /*//////////////////////////////////////////////////////////////
                            FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Claims the airdrop tokens from the specified MerkleAirdrop contract.
     * @dev This function prepares the signature components (v, r, s), logs the claiming process,
     * calls the `claim` function on the `MerkleAirdrop` contract, and logs completion.
     * @param airdrop The address of the deployed MerkleAirdrop contract.
     */
    function claimAirdrop(address airdrop) public {
        // Start broadcasting transactions from the configured account.
        vm.startBroadcast();

        // Split the concatenated signature into its v, r, and s components.
        (uint8 v, bytes32 r, bytes32 s) = splitSignature(SIGNATURE);
        console.log("Claiming Airdrop");

        // Call the `claim` function on the MerkleAirdrop contract.
        // This function requires the claiming address, amount, Merkle proof, and signature components.
        MerkleAirdrop(airdrop).claim(CLAIMING_ADDRESS, AMOUNT_TO_COLLECT, proof, v, r, s);

        // Stop broadcasting transactions.
        vm.stopBroadcast();
        console.log("Claimed Airdrop");
    }

    /**
     * @notice Splits a 65-byte Ethereum signature into its v, r, and s components.
     * @dev This is a pure function that does not read or modify contract state.
     * It reverts if the signature length is not exactly 65 bytes.
     * @param sig The 65-byte concatenated signature.
     * @return v The recovery ID (1 byte).
     * @return r The first 32 bytes of the signature.
     * @return s The second 32 bytes of the signature.
     */
    function splitSignature(bytes memory sig) public pure returns (uint8 v, bytes32 r, bytes32 s) {
        // Ensure the signature has the correct length.
        if (sig.length != 65) {
            revert ClaimAirdropScript__InvalidSignatureLength();
        }
        // Use inline assembly to efficiently extract v, r, and s from the bytes array.
        assembly {
            r := mload(add(sig, 32)) // Load r (first 32 bytes)
            s := mload(add(sig, 64)) // Load s (next 32 bytes)
            v := byte(0, mload(add(sig, 96))) // Load v (last byte)
        }
    }

    /**
     * @notice The main function to run this script.
     * @dev It retrieves the address of the most recently deployed MerkleAirdrop contract
     * and then calls the `claimAirdrop` helper function to initiate the claim.
     */
    function run() external {
        // Get the address of the most recently deployed "MerkleAirdrop" contract on the current chain.
        address mostRecentlyDeployed = DevOpsTools.get_most_recent_deployment("MerkleAirdrop", block.chainid);
        // Call the helper function to claim the airdrop from the deployed contract.
        claimAirdrop(mostRecentlyDeployed);
    }
}
