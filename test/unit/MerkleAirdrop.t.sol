// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import { MerkleAirdrop } from "../../src/MerkleAirdrop.sol";
import { BagelToken } from "../../src/BagelToken.sol";
import { Test } from "forge-std/Test.sol";
import { console } from "forge-std/console.sol";
import { DeployMerkleAirdrop } from "../../script/DeployMerkleAirdrop.s.sol";
import { ZkSyncChainChecker } from "foundry-devops/src/ZkSyncChainChecker.sol";

/**
 * @title MerkleAirdropTest
 * @author Mohamed Kamal
 * @notice This contract contains unit tests for the MerkleAirdrop contract.
 * @dev It verifies the core airdrop claiming functionality, including Merkle proof verification
 * and EIP-712 signature validation. It also handles setup for both EVM and ZkSync chains.
 */
contract MerkleAirdropTest is ZkSyncChainChecker, Test {
    /*//////////////////////////////////////////////////////////////
                           STATE VARIABLES
    //////////////////////////////////////////////////////////////*/
    MerkleAirdrop airdrop; // Instance of the MerkleAirdrop contract under test
    BagelToken token; // Instance of the BagelToken contract
    address gasPayer; // An address that pays for gas, but is not the claimant
    address user; // The user who will claim the airdrop
    uint256 userPrivKey; // Private key for the `user` address

    // Merkle tree constants (should match those used in `DeployMerkleAirdrop.s.sol` and off-chain generation)
    bytes32 merkleRoot = 0xaa5d581231e596618465a56aa0f5870ba6e20785fe436d5bfb82b08662ccc7c4;
    uint256 amountToCollect = (25 * 1e18); // Amount of tokens the `user` is eligible to collect (25 Bagel tokens)
    uint256 amountToSend = amountToCollect * 4; // Total amount of tokens to fund the airdrop contract

    // Merkle proof for the `user` address and `amountToCollect`.
    // These proofs are generated off-chain and are specific to the Merkle tree structure.
    bytes32 proofOne = 0x0fd7c981d39bece61f7499702bf59b3114a90e66b51ba2c53abdf7b62986c00a;
    bytes32 proofTwo = 0xe5ebd1e1b5a5478a944ecab36a9a954ac3b6b8216875f6524caa7a1d87096576;
    bytes32[] proof = [proofOne, proofTwo];

    /*//////////////////////////////////////////////////////////////
                                SETUP
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Sets up the testing environment before each test function runs.
     * @dev Deploys the MerkleAirdrop and BagelToken contracts. It handles deployment
     * differently based on whether the test is running on a ZkSync chain or a standard EVM chain.
     * It also initializes `gasPayer` and `user` addresses.
     */
    function setUp() public {
        // Check if the current chain is a ZkSync chain using `ZkSyncChainChecker`.
        if (!isZkSyncChain()) {
            // For standard EVM chains, use the `DeployMerkleAirdrop` script.
            DeployMerkleAirdrop deployer = new DeployMerkleAirdrop();
            (airdrop, token) = deployer.deployMerkleAirdrop();
        } else {
            // For ZkSync chains, deploy contracts directly and fund the airdrop contract.
            // This bypasses the script's specific setup if it's not compatible with ZkSync testing.
            token = new BagelToken();
            airdrop = new MerkleAirdrop(merkleRoot, token);
            token.mint(token.owner(), amountToSend);
            token.transfer(address(airdrop), amountToSend);
        }
        // Initialize `gasPayer` and `user` addresses. `makeAddrAndKey` also provides the private key.
        gasPayer = makeAddr("gasPayer");
        (user, userPrivKey) = makeAddrAndKey("user");
    }

    /*//////////////////////////////////////////////////////////////
                            HELPER FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Signs an EIP-712 message for a Merkle Airdrop claim.
     * @dev This function uses Foundry's `vm.sign` cheatcode to simulate an off-chain signature
     * by the `user` for their claim.
     * @param privKey The private key of the account that will sign the message.
     * @param account The address of the account claiming the airdrop.
     * @return v The 'v' component of the ECDSA signature.
     * @return r The 'r' component of the ECDSA signature.
     * @return s The 's' component of the ECDSA signature.
     */
    function signMessage(uint256 privKey, address account) public view returns (uint8 v, bytes32 r, bytes32 s) {
        // Get the EIP-712 typed data hash of the claim message.
        bytes32 hashedMessage = airdrop.getMessageHash(account, amountToCollect);
        // Simulate signing the message with the provided private key.
        (v, r, s) = vm.sign(privKey, hashedMessage);
    }

    /*//////////////////////////////////////////////////////////////
                             UNIT TESTS
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Tests that an eligible user can successfully claim their airdrop tokens.
     * @dev It simulates the `user` claiming tokens, with `gasPayer` paying for the transaction.
     * Verifies that the `user`'s token balance increases by the `amountToCollect`.
     */
    function testUsersCanClaim() public {
        uint256 startingBalance = token.balanceOf(user); // Get user's starting token balance

        // Get the signature from the `user` for their claim.
        vm.startPrank(user); // Prank as the user to simulate their action
        (uint8 v, bytes32 r, bytes32 s) = signMessage(userPrivKey, user);
        vm.stopPrank(); // Stop pranking

        // `gasPayer` claims the airdrop on behalf of the `user`.
        vm.prank(gasPayer); // Prank as the gas payer
        airdrop.claim(user, amountToCollect, proof, v, r, s); // Call the claim function
        uint256 endingBalance = token.balanceOf(user); // Get user's ending token balance
        console.log("Ending balance: %d", endingBalance); // Log for debugging

        // Assert that the user's balance increased by the expected amount.
        assertEq(endingBalance - startingBalance, amountToCollect);
    }
}
