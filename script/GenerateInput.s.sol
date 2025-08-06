// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import { Script } from "forge-std/Script.sol";
import { stdJson } from "forge-std/StdJson.sol"; // Import for JSON utilities (though not directly used in this script's
    // logic)
import { console } from "forge-std/console.sol";

/**
 * @title GenerateInput
 * @author Mohamed Kamal
 * @notice This script generates a JSON file containing a whitelist of addresses and their corresponding token amounts.
 * @dev The generated JSON file serves as an input for off-chain Merkle tree construction,
 * where each entry will be a leaf in the tree.
 */
contract GenerateInput is Script {
    /*//////////////////////////////////////////////////////////////
                             CONSTANTS
    //////////////////////////////////////////////////////////////*/
    // The fixed amount of tokens each whitelisted user is eligible for (25 * 1e18 for 18 decimals).
    uint256 private constant AMOUNT = 25 * 1e18;
    // The path where the generated JSON input file will be saved, relative to the project root.
    string private constant INPUT_PATH = "/script/target/input.json";

    /*//////////////////////////////////////////////////////////////
                           STATE VARIABLES
    //////////////////////////////////////////////////////////////*/
    // Array of strings to define the types of data in each whitelist entry (address, uint).
    string[] types = new string[](2);
    // Counter for the number of entries in the whitelist.
    uint256 count;
    // Array of strings holding the whitelisted addresses.
    string[] whitelist = new string[](4);

    /*//////////////////////////////////////////////////////////////
                            FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice The main function to run this script.
     * @dev It populates the `types` and `whitelist` arrays, constructs a JSON string
     * representing the whitelist data, and writes this JSON string to a file.
     * The generated file is intended to be used by an off-chain Merkle tree generator.
     */
    function run() public {
        // Define the types of data for each whitelist entry.
        types[0] = "address";
        types[1] = "uint";

        // Populate the whitelist with example addresses.
        whitelist[0] = "0x6CA6d1e2D5347Bfab1d91e883F1915560e09129D";
        whitelist[1] = "0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266";
        whitelist[2] = "0x2ea3970Ed82D5b30be821FAAD4a731D35964F7dd";
        whitelist[3] = "0xf6dBa02C01AF48Cf926579F77C9f874Ca640D91D";
        count = whitelist.length; // Set the count based on the number of addresses.

        // Create the JSON string from the whitelist data.
        string memory input = _createJSON();
        // Write the stringified JSON output to the specified file path.
        vm.writeFile(string.concat(vm.projectRoot(), INPUT_PATH), input);

        // Log a success message with the output file path.
        console.log("DONE: The output is found at %s", INPUT_PATH);
    }

    /**
     * @dev Internal helper function to construct the JSON string from the whitelist data.
     * The JSON format includes "types", "count", and "values" (mapping index to address and amount).
     * @return A string representing the JSON formatted whitelist data.
     */
    function _createJSON() internal view returns (string memory) {
        // Convert numerical values to strings for JSON concatenation.
        string memory countString = vm.toString(count);
        string memory amountString = vm.toString(AMOUNT);

        // Start building the JSON string.
        string memory json = string.concat('{ "types": ["address", "uint"], "count":', countString, ',"values": {');

        // Iterate through the whitelist to add each address and its amount to the JSON.
        for (uint256 i = 0; i < whitelist.length; i++) {
            // Add a comma separator for all entries except the last one.
            if (i == whitelist.length - 1) {
                json = string.concat(
                    json,
                    '"',
                    vm.toString(i),
                    '"',
                    ': { "0":',
                    '"',
                    whitelist[i],
                    '"',
                    ', "1":',
                    '"',
                    amountString,
                    '"',
                    " }"
                );
            } else {
                json = string.concat(
                    json,
                    '"',
                    vm.toString(i),
                    '"',
                    ': { "0":',
                    '"',
                    whitelist[i],
                    '"',
                    ', "1":',
                    '"',
                    amountString,
                    '"',
                    " },"
                );
            }
        }
        // Close the JSON string.
        json = string.concat(json, "} }");

        return json;
    }
}
