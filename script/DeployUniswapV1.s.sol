// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "forge-std/Script.sol";
import "../src/tokens/UniswapV1Factory.sol";
import "../src/tokens/DummyERC20.sol";
contract DeployUniswapV1 is Script {
function run() external {
uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
vm.startBroadcast(deployerPrivateKey);
UniswapV1Factory factory = new UniswapV1Factory();

DummyERC20 mockDAI = new DummyERC20("Dummy DAI", "dDAI");
address exchange = factory.createExchange(address(mockDAI));

console.log("UniswapV1Factory:", address(factory));
console.log("DummyERC20 (dDAI):", address(mockDAI));
console.log("UniswapV1Exchange:", exchange);
vm.stopBroadcast();
}
}
