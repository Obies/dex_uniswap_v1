# MiniUniswapV1

A decentralized automated market maker (AMM) built with **Solidity** and **Foundry**, inspired by the core architecture of Uniswap V1. It implements the foundational building blocks of an on-chain token swap protocol—including a factory contract, exchange pool, and ERC-20 token integration—allowing users to provide liquidity and execute decentralized swaps.

Deployed on the **Ethereum Sepolia** testnet using encrypted Foundry keystores rather than plaintext private keys.

---

## Architecture

| Contract | File | Description |
|---|---|---|
| UniswapV1Factory | src/UniswapV1Factory.sol | Smart contract that creates and tracks Exchange pairs for ERC-20 tokens |
| UniswapV1Exchange | src/UniswapV1Exchange.sol | Core liquidity pool handling ETH/ERC-20 deposits, withdrawals, LP shares, and swaps |
| MockERC20 | src/MockERC20.sol | Test ERC-20 token used for local testing and Sepolia pool liquidity |

---

## Deployed Contracts (Sepolia Testnet)

* **Network:** Ethereum Sepolia (`chainId: 11155111`)
* **Explorer:** [Sepolia Etherscan](https://sepolia.etherscan.io/)

| Contract | Address | Status |
|---|---|---|
| UniswapV1Factory | 0x961b7E3703b0F2dDDD40cA953F612130Ab420739 | Verified / Check on Etherscan |
| MockERC20 | 0x605A356e06B4873180782aC7614e2044BCEFf5C7 | Verified / Check on Etherscan |

> **Note:** Exact deployed addresses and transaction hashes can be found locally in `broadcast/DeployUniswapV1.s.sol/11155111/run-latest.json`.

---

## Tech Stack

* **Smart Contracts:** Solidity
* **Framework:** [Foundry](https://getfoundry.sh/) (`forge`, `cast`, `anvil`)
* **RPC Provider:** Alchemy (Sepolia)
* **Verification:** Etherscan API

---

## Security Practices

This project avoids storing plaintext private keys in `.env` files or source code:

* **Encrypted Keystores:** Deployment keys are imported into Foundry's encrypted keystore (`~/.foundry/keystores/`) using `cast wallet import` and referenced via `--account` at deploy time.
* **Git Hygiene:** .gitignore excludes .env, out/, cache/, and broadcast/ (note that Foundry writes resolved RPC URLs into cache/, so it must remain out of version control).

---

## Getting Started

### Prerequisites

* [Foundry](https://getfoundry.sh/) (`curl -L https://getfoundry.sh/install | bash && foundryup`)
* Git Bash or WSL (if running on Windows)
* An Alchemy Sepolia RPC URL and Etherscan API key

### 1. Clone and Install Dependencies

```bash
git clone https://github.com/Obies/mini-uniswap-v1.git
cd mini-uniswap-v1
forge install
