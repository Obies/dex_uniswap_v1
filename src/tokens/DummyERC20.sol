// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

//The dummyERC20 crypto token imports the secure openzeppelin ERC20 contract
//and uses its secure features/methods
contract DummyERC20 is ERC20 {

constructor(string memory name_, string memory symbol_) ERC20(name_, symbol_) {
_mint(msg.sender, 1_000_000 * 10 ** decimals());
}

//This function mints dummyERC20 tokens on the Sepolia testnet
function faucetMint(address to, uint256 amount) external {
require(amount <= 10_000 * 10 ** decimals(), "dummyERC20: MAX_FAUCET_EXCEEDED");
_mint(to, amount);
}
}