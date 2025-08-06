# Foundry Merkle Airdrop Project

## Project Overview

This project implements a secure and efficient **Merkle Tree-based Airdrop** system, entirely developed within the Foundry framework. The primary objective is to facilitate the decentralized distribution of ERC20 tokens (`BagelToken`) to a predefined list of eligible recipients. By leveraging a Merkle Tree, the system allows for large-scale airdrops with minimal on-chain storage costs and efficient proof verification, ensuring that only authorized users can claim their allocated tokens.

This setup provides a transparent and verifiable method for distributing tokens, where the eligibility and allocated amount for each claimant are cryptographically proven against a Merkle root stored on-chain. Additionally, it incorporates EIP-712 signed claims for enhanced security, ensuring that claims are authorized by a designated signer.

## Core Features

* **Merkle Tree Verification**: Claims are rigorously validated against a Merkle root stored in the `MerkleAirdrop` contract. This enables highly efficient on-chain verification of off-chain generated eligibility lists, reducing gas costs for large recipient sets.

* **ERC20 Token Distribution**: Specifically designed for the secure and automated distribution of ERC20 tokens (exemplified by `BagelToken` in this project) to eligible addresses.

* **Secure Claim Process with EIP-712 Signatures**: Users must provide a cryptographic Merkle proof *and* a valid EIP-712 signature for their claim message. This dual-verification mechanism ensures that only pre-approved and authorized individuals can receive their airdrop, adding an extra layer of security and flexibility.

* **Single Claim Per Address**: The `MerkleAirdrop` contract tracks claimed addresses, preventing multiple claims and ensuring fair distribution.

* **Gas-Efficient**: Merkle tree verification is inherently gas-efficient, making this solution suitable for airdrops involving a large number of recipients.

* **Foundry-Native Development**: Fully utilizes Foundry's powerful toolkit for streamlined smart contract development, robust testing, and efficient deployment.

## Technological Stack

This project is built upon a modern and efficient Web3 development stack:

* **[Foundry](https://book.getfoundry.sh/)**: A high-performance, developer-centric toolkit for Ethereum smart contract development. It includes `forge` for compiling, testing, and deploying, and `cast` for command-line interaction.
* **[Solidity](https://soliditylang.org/)**: The primary programming language for writing smart contracts on the Ethereum Virtual Machine (EVM).
* **[OpenZeppelin Contracts](https://openzeppelin.com/contracts/)**: A library of battle-tested smart contracts, providing secure and audited implementations for ERC20 tokens, Merkle proof verification (`MerkleProof`), and EIP-712 utilities.
* **[Murky](https://github.com/dmfxyz/murky)**: A Solidity library for Merkle tree operations, used for generating proofs and roots directly within Foundry scripts.
* **[Merkle Trees](https://en.wikipedia.org/wiki/Merkle_tree)**: A cryptographic data structure used to verify the integrity and authenticity of data efficiently. For off-chain generation, a JavaScript library (like `merkletreejs`) is typically used.

## Getting Started

Follow these steps to set up and run the Merkle Airdrop project on your local machine.

### Prerequisites

Before you begin, ensure you have the following installed:

* **Foundry**: Install Foundry by following the instructions on the [official Foundry Book](https://book.getfoundry.sh/getting-started/installation).
* **Git**: Ensure Git is installed for cloning the repository.
* **Node.js & npm/yarn**: Required for generating Merkle roots and proofs off-chain (if you choose to use a JavaScript helper script).
* **`.env` file**: Create a `.env` file in the root directory of your project. This file will store your sensitive environment variables (e.g., RPC URLs, private keys). An example `.env.example` file will be provided for guidance.

### Project Setup

1.  **Clone the repository**:
    ```bash
    git clone [your-repository-url] # Replace with your project's GitHub URL
    cd [your-project-directory]     # Navigate into the cloned project
    ```

2.  **Initialize Foundry & Install Dependencies**:
    ```bash
    forge init --force # Initializes a new Foundry project structure (if not already done)
    make install       # Executes Makefile command to install required Git submodules (e.g., OpenZeppelin, Murky)
    ```

3.  **Install JavaScript Dependencies (Optional - for Merkle Tree generation)**:
    If you plan to use a JavaScript script for off-chain Merkle tree generation, install its dependencies:
    ```bash
    npm install # or yarn install
    ```
    *(Ensure your `package.json` includes `merkletreejs` and `keccak256` dependencies.)*

## Usage Guide

This section details how to build, test, generate Merkle data, deploy, and interact with your Merkle Airdrop contract.

### 1. Generate Merkle Root and Proofs

This is a **crucial first step** for any Merkle Airdrop. You will use the `GenerateInput.s.sol` and `MakeMerkle.s.sol` Foundry scripts to prepare the necessary on-chain Merkle root and off-chain proofs.

* **Generate Input Data**: This script creates a `input.json` file containing the whitelist addresses and their amounts.
    ```bash
    forge script script/GenerateInput.s.sol --broadcast
    ```

* **Generate Merkle Root and Proofs**: This script reads `input.json`, constructs the Merkle tree, calculates the root, and generates individual proofs. It outputs a `output.json` file containing all proofs and the root.
    ```bash
    forge script script/MakeMerkle.s.sol --broadcast
    ```
    *(The `output.json` will contain entries like `{"inputs": ["0x...", "amount"], "proof": ["0x...", ...], "root": "0x...", "leaf": "0x..."}`. You'll use these values for deployment and claiming.)*

### 2. Build and Compile Contracts

Compile all Solidity smart contracts and scripts. This process checks for syntax errors and generates the necessary artifacts.

```bash
forge build
```

### 3. Testing

Run the comprehensive test suite to ensure the correctness and security of your Merkle Airdrop contract.

* **Run All Tests**:
    ```bash
    forge test
    ```

* **Run Specific Test**:
    ```bash
    forge test --match-test <testFunctionName>
    # Example: forge test --match-test testUsersCanClaim
    ```

* **Generate Code Coverage Report**:
    ```bash
    forge coverage
    ```
    For a detailed report showing untested code paths:
    ```bash
    forge coverage --report debug > coverage.txt
    ```

* **Debug a Test**: Step through the contract's execution opcode by opcode for in-depth analysis.
    ```bash
    forge test --debug <testFunctionName>
    ```

### 4. Local Development Chain (Anvil)

Anvil is Foundry's fast local Ethereum blockchain, ideal for rapid prototyping and testing.

* **Start Anvil**: Open a new terminal and run:
    ```bash
    anvil -m 'test test test test test test test test test test test junk' --steps-tracing --block-time 1
    ```
    (Keep this terminal running while you deploy/test locally.)

### 5. Deployment

Deploy your `BagelToken` and `MerkleAirdrop` contracts to your local Anvil chain or a public testnet. Ensure your `.env` file is correctly configured with the required RPC URLs and private keys.

* **Deploy Merkle Airdrop System**:
    *(This script deploys both `BagelToken` and `MerkleAirdrop`, then funds the airdrop contract.)*
    ```bash
    forge script script/DeployMerkleAirdrop.s.sol:DeployMerkleAirdrop --rpc-url <YOUR_RPC_URL> --private-key <YOUR_PRIVATE_KEY> --broadcast
    ```
    *(Note: The `ROOT` constant in `DeployMerkleAirdrop.s.sol` must match the Merkle root generated in step 1.)*

### 6. Claiming the Airdrop

Users can claim their allocated tokens by executing the `ClaimAirdrop` script.

* **Claim Airdrop Tokens**:
    *(You will need the `CLAIMING_ADDRESS`, `AMOUNT_TO_COLLECT`, `proof`, and `SIGNATURE` from your `output.json` and a separate signing process for the EIP-712 message.)*
    ```bash
    forge script script/ClaimAirdrop.s.sol:ClaimAirdrop --rpc-url <YOUR_RPC_URL> --private-key <YOUR_PRIVATE_KEY> --broadcast
    ```
    *(**Important**: The `SIGNATURE` in `ClaimAirdrop.s.sol` must be generated by the owner of the airdrop for the specific `CLAIMING_ADDRESS` and `AMOUNT_TO_COLLECT` using EIP-712. You might use the `SplitSignature.s.sol` script to help parse signatures.)*

### 7. Utility: Split Signature

This script helps in parsing a full 65-byte signature into its `v`, `r`, and `s` components, which are often required by Solidity functions.

* **Split Signature**:
    *(Ensure you have a `signature.txt` file in your project root containing the raw 65-byte signature.)*
    ```bash
    forge script script/SplitSignature.s.sol:SplitSignature --rpc-url <YOUR_RPC_URL>
    ```

### Command-Line Interaction with `cast`

`cast` is Foundry's powerful CLI tool for direct interaction with EVM blockchains and smart contracts.

* **Get Merkle Root**:
    ```bash
    cast call <MERKLE_AIRDROP_CONTRACT_ADDRESS> "getMerkleRoot()(bytes32)" --rpc-url <your_rpc_url>
    ```

* **Check if Address has Claimed**:
    ```bash
    cast call <MERKLE_AIRDROP_CONTRACT_ADDRESS> "hasClaimed(address)(bool)" <ADDRESS_TO_CHECK> --rpc-url <your_rpc_url>
    ```

* **Get Airdrop Token Address**:
    ```bash
    cast call <MERKLE_AIRDROP_CONTRACT_ADDRESS> "getAirdropToken()(address)" --rpc-url <your_rpc_url>
    ```

* **Check BagelToken Balance**:
    ```bash
    cast call <BAGEL_TOKEN_CONTRACT_ADDRESS> "balanceOf(address)(uint256)" <ADDRESS_TO_CHECK> --rpc-url <your_rpc_url>
    