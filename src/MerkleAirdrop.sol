// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import { MerkleProof } from "@openzeppelin/contracts/utils/cryptography/MerkleProof.sol";
import { IERC20, SafeERC20 } from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import { EIP712 } from "@openzeppelin/contracts/utils/cryptography/EIP712.sol";
import { SignatureChecker } from "@openzeppelin/contracts/utils/cryptography/SignatureChecker.sol"; // Not directly used
    // in _isValidSignature but imported
import { ECDSA } from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import { MessageHashUtils } from "@openzeppelin/contracts/utils/cryptography/MessageHashUtils.sol"; // Not directly used
    // in getMessageHash but useful for EIP712

/**
 * @title MerkleAirdrop
 * @author Mohamed Kamal
 * @notice This contract facilitates an ERC20 token airdrop using a Merkle tree for eligibility verification
 * and EIP-712 signed claims for enhanced security and gas efficiency.
 * @dev Users can claim tokens if they can provide a valid Merkle proof and a signed message from a designated signer.
 */
contract MerkleAirdrop is EIP712 {
    // ECDSA library for signature recovery.
    using ECDSA for bytes32;
    // SafeERC20 library to prevent common ERC20 attack vectors (e.g., reentrancy on transfers).
    using SafeERC20 for IERC20; // Prevent sending tokens to recipients who can’t receive

    /*//////////////////////////////////////////////////////////////
                                ERRORS
    //////////////////////////////////////////////////////////////*/
    // Custom error for when a provided Merkle proof is invalid.
    error MerkleAirdrop__InvalidProof();
    // Custom error for when an address attempts to claim tokens more than once.
    error MerkleAirdrop__AlreadyClaimed();
    // Custom error for when a provided signature is invalid or does not match the expected signer.
    error MerkleAirdrop__InvalidSignature();

    /*//////////////////////////////////////////////////////////////
                           STATE VARIABLES
    //////////////////////////////////////////////////////////////*/
    // Immutable ERC20 token contract address that will be distributed in the airdrop.
    IERC20 private immutable i_airdropToken;
    // Immutable Merkle root hash, representing the cryptographic summary of all eligible recipients and amounts.
    bytes32 private immutable i_merkleRoot;
    // Mapping to keep track of which addresses have already claimed their airdrop, preventing double claims.
    mapping(address => bool) private s_hasClaimed;

    /*//////////////////////////////////////////////////////////////
                             TYPE DECLARATIONS
    //////////////////////////////////////////////////////////////*/
    // Typehash for the EIP-712 `AirdropClaim` struct, used in message signing.
    bytes32 private constant MESSAGE_TYPEHASH = keccak256("AirdropClaim(address account,uint256 amount)");

    // Struct defining the data structure for an airdrop claim message, used in EIP-712 signing.
    struct AirdropClaim {
        address account; // The address of the claimant.
        uint256 amount; // The amount of tokens the claimant is eligible for.
    }

    /*//////////////////////////////////////////////////////////////
                                EVENTS
    //////////////////////////////////////////////////////////////*/
    // Emitted when an account successfully claims their airdrop tokens.
    event Claimed(address account, uint256 amount);
    // Emitted when the Merkle root is updated (though not implemented in this version, common for upgradeable
    // contracts).
    event MerkleRootUpdated(bytes32 newMerkleRoot);

    /*//////////////////////////////////////////////////////////////
                            CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Constructor for the MerkleAirdrop contract.
     * @dev Initializes the contract with the Merkle root and the ERC20 token to be airdropped.
     * It also calls the `EIP712` constructor to set the domain separator for signed messages.
     * @param merkleRoot The Merkle root hash generated off-chain from the whitelist.
     * @param airdropToken The address of the ERC20 token contract to be distributed.
     */
    constructor(bytes32 merkleRoot, IERC20 airdropToken) EIP712("Merkle Airdrop", "1.0.0") {
        i_merkleRoot = merkleRoot;
        i_airdropToken = airdropToken;
    }

    /*//////////////////////////////////////////////////////////////
                            EXTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Allows an eligible user to claim their airdrop tokens.
     * @dev To claim, the user must provide:
     * 1. Their `account` address and `amount` of tokens they are eligible for.
     * 2. A `merkleProof` to prove their inclusion in the Merkle tree.
     * 3. A valid EIP-712 signature (v, r, s) from a designated signer (e.g., the airdrop creator)
     * for their claim message.
     * This function prevents double claims and reverts if any verification fails.
     * @param account The address of the account attempting to claim.
     * @param amount The amount of tokens `account` is eligible to claim.
     * @param merkleProof The Merkle proof for `account` and `amount`.
     * @param v The 'v' component of the ECDSA signature.
     * @param r The 'r' component of the ECDSA signature.
     * @param s The 's' component of the ECDSA signature.
     */
    function claim(
        address account,
        uint256 amount,
        bytes32[] calldata merkleProof,
        uint8 v,
        bytes32 r,
        bytes32 s
    )
        external
    {
        // 1. Check if the account has already claimed.
        if (s_hasClaimed[account]) {
            revert MerkleAirdrop__AlreadyClaimed();
        }

        // 2. Verify the EIP-712 signature.
        // It checks if the `account` (expected signer) actually signed the `getMessageHash`.
        if (!_isValidSignature(account, getMessageHash(account, amount), v, r, s)) {
            revert MerkleAirdrop__InvalidSignature();
        }

        // 3. Verify the Merkle proof.
        // Calculate the leaf node hash for the given account and amount.
        bytes32 leaf = keccak256(bytes.concat(keccak256(abi.encode(account, amount))));
        // Verify the leaf against the Merkle root using the provided proof.
        if (!MerkleProof.verify(merkleProof, i_merkleRoot, leaf)) {
            revert MerkleAirdrop__InvalidProof();
        }

        // All checks passed: Mark as claimed, emit event, and transfer tokens.
        s_hasClaimed[account] = true; // Prevent future claims by this account
        emit Claimed(account, amount); // Emit event for successful claim
        i_airdropToken.safeTransfer(account, amount); // Transfer tokens using SafeERC20
    }

    /*//////////////////////////////////////////////////////////////
                            PUBLIC FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Calculates the EIP-712 typed data hash for an airdrop claim message.
     * @dev This hash is what a user needs to sign off-chain to prove their claim.
     * It includes the domain separator (from EIP712) and the hash of the `AirdropClaim` struct.
     * @param account The address of the claimant.
     * @param amount The amount of tokens the claimant is eligible for.
     * @return The EIP-712 typed data hash (bytes32).
     */
    function getMessageHash(address account, uint256 amount) public view returns (bytes32) {
        // _hashTypedDataV4 combines the EIP-712 domain separator with the hash of the message struct.
        return _hashTypedDataV4(
            keccak256(abi.encode(MESSAGE_TYPEHASH, AirdropClaim({ account: account, amount: amount })))
        );
    }

    /*//////////////////////////////////////////////////////////////
                        VIEW AND PURE FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Returns the Merkle root stored in the contract.
     * @return The immutable Merkle root hash.
     */
    function getMerkleRoot() external view returns (bytes32) {
        return i_merkleRoot;
    }

    /**
     * @notice Returns the address of the ERC20 token being airdropped.
     * @return The IERC20 interface of the airdrop token.
     */
    function getAirdropToken() external view returns (IERC20) {
        return i_airdropToken;
    }

    /**
     * @notice Checks if a given account has already claimed their airdrop.
     * @param account The address to check.
     * @return True if the account has claimed, false otherwise.
     */
    function hasClaimed(address account) external view returns (bool) {
        return s_hasClaimed[account];
    }

    /*//////////////////////////////////////////////////////////////
                            INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /**
     * @dev Verifies if the recovered signer from a signature matches the expected signer.
     * This function uses ECDSA's `tryRecover` to get the signer from the digest and signature components.
     * @param signer The expected address of the signer.
     * @param digest The message hash that was signed.
     * @param _v The 'v' component of the signature.
     * @param _r The 'r' component of the signature.
     * @param _s The 's' component of the signature.
     * @return True if the `actualSigner` matches the `signer`, false otherwise.
     */
    function _isValidSignature(
        address signer,
        bytes32 digest,
        uint8 _v,
        bytes32 _r,
        bytes32 _s
    )
        internal
        pure
        returns (bool)
    {
        // ECDSA.tryRecover attempts to recover the signer address from the signed digest and signature components.
        (
            address actualSigner,
            /*ECDSA.RecoverError recoverError*/
            // Error enum, commented out as not used for direct check
            ,
            /*bytes32 signatureLength*/
            // Signature length, commented out as not used for direct check
        ) = ECDSA.tryRecover(digest, _v, _r, _s);
        // Return true if the recovered signer matches the expected signer.
        return (actualSigner == signer);

        // Alternative implementation using SignatureChecker (requires `bytes memory signature = abi.encodePacked(_r,
        // _s, _v);`)
        // function _isValidSignature(
        //     address signer,
        //     bytes32 digest,
        //     uint8 _v,
        //     bytes32 _r,
        //     bytes32 _s
        // )
        // internal view returns (bool) {
        //     bytes memory signature = abi.encode(_v, _r, _s); // Note: This encoding might differ based on how
        // signature is handled
        //     return SignatureChecker.isValidSignatureNow(signer, digest, signature);
        // }
    }
}
