// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import { Script, console } from "forge-std/Script.sol";

/**
 * @title SplitSignature
 * @author Mohamed Kamal
 * @notice This script provides a utility to split a 65-byte Ethereum signature into its v, r, and s components.
 * @dev It reads a signature from a file, parses it, and then logs the individual components.
 * This is particularly useful for preparing signatures for on-chain verification functions.
 */
contract SplitSignature is Script {
    /*//////////////////////////////////////////////////////////////
                                ERRORS
    //////////////////////////////////////////////////////////////*/
    // Custom error for when the provided signature has an invalid length.
    error __SplitSignatureScript__InvalidSignatureLength();

    /*//////////////////////////////////////////////////////////////
                            FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Splits a 65-byte Ethereum signature into its v, r, and s components.
     * @dev This is a pure function that does not read or modify contract state.
     * It reverts if the signature length is not exactly 65 bytes.
     * @param sig The 65-byte concatenated signature.
     * @return v The recovery ID (1 byte).
     * @return r The first 32 bytes of the signature.
     * @return s The second 32 bytes of the signature.
     */
    function splitSignature(bytes memory sig) internal pure returns (uint8 v, bytes32 r, bytes32 s) {
        // Ensure the signature has the correct length.
        if (sig.length != 65) {
            revert __SplitSignatureScript__InvalidSignatureLength();
        }

        // Use inline assembly to efficiently extract v, r, and s from the bytes array.
        // The signature is typically structured as r (32 bytes) || s (32 bytes) || v (1 byte).
        assembly {
            r := mload(add(sig, 32)) // Load r: starts at offset 32 (after the length of the bytes array)
            s := mload(add(sig, 64)) // Load s: starts at offset 64
            v := byte(0, mload(add(sig, 96))) // Load v: the last byte, at offset 96
        }
    }

    /**
     * @notice The main function to run this script.
     * @dev It reads a signature from a file named "signature.txt", parses it into bytes,
     * splits it into v, r, and s components, and then logs these values to the console.
     */
    function run() external {
        // Read the signature string from "signature.txt" file.
        string memory sig = vm.readFile("signature.txt");
        // Parse the string representation of the signature into a bytes array.
        bytes memory sigBytes = vm.parseBytes(sig);

        // Split the bytes signature into its v, r, and s components.
        (uint8 v, bytes32 r, bytes32 s) = splitSignature(sigBytes);

        // Log the extracted v, r, and s values to the console for inspection.
        console.log("v value:");
        console.log(v);
        console.log("r value:");
        console.logBytes32(r);
        console.log("s value:");
        console.logBytes32(s);
    }
}
