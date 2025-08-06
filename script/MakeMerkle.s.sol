// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import { Script } from "forge-std/Script.sol";
import { stdJson } from "forge-std/StdJson.sol";
import { console } from "forge-std/console.sol";
import { Merkle } from "murky/src/Merkle.sol";
import { ScriptHelper } from "murky/script/common/ScriptHelper.sol";

/**
 * @title MakeMerkle
 * @author Mohamed Kamal
 * @notice This script generates Merkle tree proofs and the Merkle root from a predefined input JSON file.
 * @dev It reads a whitelist of addresses and amounts, constructs Merkle tree leaves,
 * computes the Merkle root, generates proofs for each leaf, and writes the results to an output JSON file.
 * This script leverages `murky` for Merkle tree operations and `forge-std` for JSON parsing and file I/O.
 */
contract MakeMerkle is Script, ScriptHelper {
    // Enables us to use the JSON cheatcodes for strings.
    using stdJson for string;

    /*//////////////////////////////////////////////////////////////
                           STATE VARIABLES
    //////////////////////////////////////////////////////////////*/

    // Instance of the Merkle contract from Murky library to perform Merkle tree operations.
    Merkle private m = new Merkle();

    // Paths for input and output JSON files, relative to the project root.
    string private inputPath = "/script/target/input.json";
    string private outputPath = "/script/target/output.json";

    // Content of the input JSON file, read at contract initialization.
    string private elements = vm.readFile(string.concat(vm.projectRoot(), inputPath));
    // Array of strings defining the types of data in each Merkle tree leaf (e.g., "address", "uint").
    string[] private types = elements.readStringArray(".types");
    // The total number of leaf nodes (entries) in the Merkle tree.
    uint256 private count = elements.readUint(".count");

    // Array to store the computed hash of each leaf node.
    bytes32[] private leafs = new bytes32[](count);
    // Array to store the stringified input data for each leaf (e.g., ["address", "amount"]).
    string[] private inputs = new string[](count);
    // Array to store the stringified JSON output for each leaf, including its proof and the root.
    string[] private outputs = new string[](count);

    // The final stringified JSON containing all proofs and the root.
    string private output;

    /*//////////////////////////////////////////////////////////////
                            HELPER FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /**
     * @dev Constructs the JSON path to access values for a specific index and element within the input JSON.
     * @param i The index of the whitelist entry (e.g., 0, 1, 2...).
     * @param j The index of the element within the entry (e.g., 0 for address, 1 for amount).
     * @return The JSON path string (e.g., ".values.0.0" for the address of the first entry).
     */
    function getValuesByIndex(uint256 i, uint256 j) internal pure returns (string memory) {
        return string.concat(".values.", vm.toString(i), ".", vm.toString(j));
    }

    /**
     * @dev Generates a JSON string entry for a single Merkle tree output, containing inputs, proof, root, and leaf
     * hash.
     * @param _inputs A JSON array string of the original input values (e.g., `["0x...", "100"]`).
     * @param _proof A JSON array string of the Merkle proof hashes.
     * @param _root The Merkle root hash as a string.
     * @param _leaf The hash of the specific leaf node as a string.
     * @return A JSON string representing one entry in the final output file.
     */
    function generateJsonEntries(
        string memory _inputs,
        string memory _proof,
        string memory _root,
        string memory _leaf
    )
        internal
        pure
        returns (string memory)
    {
        string memory result = string.concat(
            "{",
            "\"inputs\":",
            _inputs, // JSON array string of inputs
            ",",
            "\"proof\":",
            _proof, // JSON array string of proof
            ",",
            "\"root\":\"0x", // Merkle root (prefixed with 0x)
            _root,
            "\",",
            "\"leaf\":\"0x", // Leaf hash (prefixed with 0x)
            _leaf,
            "\"",
            "}"
        );
        return result;
    }

    /*//////////////////////////////////////////////////////////////
                            MAIN EXECUTION
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Reads the input file, generates Merkle tree leaves, computes the root and proofs,
     * and writes the entire structure to an output JSON file.
     * @dev This is the main function to run the script. It iterates through each entry in the whitelist,
     * converts it to the appropriate data types, hashes it to form a leaf, and then generates
     * the proof and root for each leaf. Finally, it compiles all results into a single JSON output file.
     *
     * To use:
     * 1. Run `forge script script/GenerateInput.s.sol` to generate the input file (`input.json`).
     * 2. Run `forge script script/MakeMerkle.s.sol` to generate the output file (`output.json`).
     * 3. The output file will be generated in `/script/target/output.json`.
     */
    function run() public {
        console.log("Generating Merkle Proof for %s", inputPath);

        // Loop through each entry in the whitelist to process it into a Merkle leaf.
        for (uint256 i = 0; i < count; ++i) {
            // `input` stores stringified data (e.g., "0xAddress", "100").
            string[] memory input = new string[](types.length);
            // `data` stores actual bytes32 representations for hashing.
            bytes32[] memory data = new bytes32[](types.length);

            // Inner loop to process each field (e.g., address, amount) within an entry.
            for (uint256 j = 0; j < types.length; ++j) {
                if (compareStrings(types[j], "address")) {
                    address value = elements.readAddress(getValuesByIndex(i, j));
                    // Convert address (20 bytes) to bytes32 by padding with zeros.
                    // Cast to uint160 (20 bytes) -> uint256 (32 bytes) -> bytes32.
                    data[j] = bytes32(uint256(uint160(value)));
                    input[j] = vm.toString(value);
                } else if (compareStrings(types[j], "uint")) {
                    // Read uint as string and parse it.
                    uint256 value = vm.parseUint(elements.readString(getValuesByIndex(i, j)));
                    data[j] = bytes32(value);
                    input[j] = vm.toString(value);
                }
            }
            // Create the hash for the Merkle tree leaf node.
            // 1. `abi.encode(data)`: ABI-encodes the `bytes32[]` array. This includes a 64-byte header (offset and
            // length).
            // 2. `ltrim64(...)`: Removes the first 64 bytes (header) from the ABI-encoded bytes.
            // 3. `keccak256(...)`: Hashes the trimmed bytes. This is the inner hash (e.g., `hash(address, amount)`).
            // 4. `bytes.concat(...)`: Converts the `bytes32` hash into `bytes` for the final `keccak256` input.
            // 5. `keccak256(...)`: Performs the final hash for the leaf node. This double hashing protects against
            // preimage attacks.
            leafs[i] = keccak256(bytes.concat(keccak256(ltrim64(abi.encode(data)))));
            // Store the stringified input values for this leaf.
            inputs[i] = stringArrayToString(input);
        }

        // Loop through each leaf to generate its proof and the overall Merkle root.
        for (uint256 i = 0; i < count; ++i) {
            // Get the Merkle proof for the current leaf and convert it to a JSON array string.
            string memory proof = bytes32ArrayToString(m.getProof(leafs, i));
            // Get the Merkle root of the entire tree and convert it to a string.
            string memory root = vm.toString(m.getRoot(leafs));
            // Get the hash of the current leaf node and convert it to a string.
            string memory leaf = vm.toString(leafs[i]);
            // Get the stringified input values for the current leaf.
            string memory input = inputs[i];

            // Generate the JSON entry for the current leaf, including its inputs, proof, root, and leaf hash.
            outputs[i] = generateJsonEntries(input, proof, root, leaf);
        }

        // Stringify the array of individual JSON entries into a single JSON array string.
        output = stringArrayToArrayString(outputs);
        // Write the final JSON output (the tree dump) to the specified file.
        vm.writeFile(string.concat(vm.projectRoot(), outputPath), output);

        console.log("DONE: The output is found at %s", outputPath);
    }
}
