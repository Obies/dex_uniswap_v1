// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "./UniswapV1Exchange.sol";

//This contract helps regulate the prevention of duplicate Liquidity Pools for the ERC20 token reserve
//and it deploys unique exchanges(order books) for LP, in this case being UniswapV1Exchange
contract UniswapV1Factory {
//Global variables used throughout the smart contract application
mapping(address => address) public getExchange;
address[] public allExchanges; //stores a list array of crypto token exchange LP addresses e.g ETH, BTC, Solana

//Event - gives a notification when the smart contract function is executed
event NewExchange(address indexed token, address indexed exchange);

//functions - used throughout the SC application and perform a specific task
//of creating an Exchange to perform transactions on for the ETH reserve(x) in this code 
function createExchange(address token) external returns (address exchange) {
require(token != address(0), "Factory: INVALID_TOKEN");
require(getExchange[token] == address(0), "Factory: EXCHANGE_EXISTS");
UniswapV1Exchange newExchange = new UniswapV1Exchange(token);
exchange = address(newExchange);
getExchange[token] = exchange;
allExchanges.push(exchange);
emit NewExchange(token, exchange);
}

function getExchangeCount() external view returns (uint256) {
return allExchanges.length;
}
}