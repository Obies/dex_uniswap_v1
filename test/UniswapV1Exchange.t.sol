// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
//Imports the files with their functions to test and 
//pass successfully
import "forge-std/Test.sol";
import "../src/tokens/UniswapV1Factory.sol";
import "../src/tokens/UniswapV1Exchange.sol";
import "../src/tokens/DummyERC20.sol";

//This contract tests Liquidity provisioning, swap math for transactions
//and deadline/slippage reverts(cancel a transaction if conditions are unfavourable before going onchain)
contract UniswapV1ExchangeTest is Test {
UniswapV1Factory factory;
UniswapV1Exchange exchange;
DummyERC20 token;
address alice = address(0x1);
address bob = address(0x2);

function setUp() public {
factory = new UniswapV1Factory();
token = new DummyERC20("Dummy DAI", "dDAI");
address exAddr = factory.createExchange(address(token));
exchange = UniswapV1Exchange(payable(exAddr));
vm.deal(alice, 50 ether);
vm.deal(bob, 50 ether);
token.faucetMint(alice, 5_000 * 10 ** 18);
}

function testAddLiquidityAndSwap() public {
vm.startPrank(alice);
token.approve(address(exchange), 1_000 * 10 ** 18);
exchange.addLiquidity{value: 10 ether}(1_000 * 10 ** 18, block.timestamp + 300);
vm.stopPrank();
vm.startPrank(bob);
uint256 expected = exchange.getAmountOut(1 ether, 10 ether, 1_000 * 10 ** 18);
exchange.ethToTokenSwap{value: 1 ether}(expected, block.timestamp + 300);
assertEq(token.balanceOf(bob), expected);
vm.stopPrank();
}
function testRevertOnExpiredDeadline() public {
vm.startPrank(alice);
token.approve(address(exchange), 100 * 10 ** 18);
vm.expectRevert("Exchange: EXPIRED_TRANSACTION");
exchange.addLiquidity{value: 1 ether}(100 * 10 ** 18, block.timestamp - 1);
vm.stopPrank();
}
}
