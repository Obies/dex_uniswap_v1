// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title UniswapV1Exchange
 * @notice Constant Product AMM (ETH <-> ERC20) with LP token accounting,
 *         deadline checks, slippage bounds, and reentrancy protection.
 */

 //This contract is the central point where the Liquidity Pool for the 
 // ETH reserve(x) and ERC20 token reserve(y) live with a constant product formule
 // x * y = k(remains constant)
contract UniswapV1Exchange is ERC20, ReentrancyGuard {
    address public immutable tokenAddress;
    address public immutable factoryAddress;

    event LiquidityAdded(
        address indexed provider,
        uint256 ethAmount,
        uint256 tokenAmount,
        uint256 lpTokensMinted
    );
    event LiquidityRemoved(
        address indexed provider,
        uint256 ethAmount,
        uint256 tokenAmount,
        uint256 lpTokensBurned
    );
    event TokenPurchase(
        address indexed buyer,
        uint256 ethSold,
        uint256 tokensBought
    );
    event EthPurchase(
        address indexed buyer,
        uint256 tokensSold,
        uint256 ethBought
    );

    modifier checkDeadline(uint256 deadline) {
        require(block.timestamp <= deadline, "Exchange: EXPIRED_TRANSACTION");
        _;
    }

    constructor(address _token) ERC20("MiniUniswap V1 LP", "UNI-V1-LP") {
        require(_token != address(0), "Exchange: INVALID_TOKEN");
        tokenAddress = _token;
        factoryAddress = msg.sender;
    }

    /// @notice Returns the ERC-20 token reserve held by this pool.
    function getTokenReserve() public view returns (uint256) {
        return IERC20(tokenAddress).balanceOf(address(this));
    }

    /**
     * @notice Adds ETH and ERC-20 liquidity to the pool and mints LP tokens.
     * @dev Initial liquidity sets the exchange rate; subsequent deposits must
     *      preserve the existing ETH/token ratio.
     */
    function addLiquidity(uint256 _maxTokens, uint256 _deadline)
        external
        payable
        nonReentrant
        checkDeadline(_deadline)
        returns (uint256)
    {
        require(msg.value > 0, "Exchange: ZERO_ETH");
        uint256 totalLP = totalSupply();

        if (totalLP == 0) {
            uint256 tokenAmount = _maxTokens;
            require(tokenAmount > 0, "Exchange: ZERO_INITIAL_TOKENS");

            // Capture ETH balance before external transfer so minting precedes effects/calls
            uint256 initialLP = msg.value;
            _mint(msg.sender, initialLP);

            require(
                IERC20(tokenAddress).transferFrom(msg.sender, address(this), tokenAmount),
                "Exchange: TRANSFER_FAILED"
            );

            emit LiquidityAdded(msg.sender, msg.value, tokenAmount, initialLP);
            return initialLP;
        } else {
            uint256 ethReserve = address(this).balance - msg.value;
            uint256 tokenReserve = getTokenReserve();
            require(ethReserve > 0 && tokenReserve > 0, "Exchange: EMPTY_RESERVES");

            uint256 tokenAmount = (msg.value * tokenReserve) / ethReserve;
            require(tokenAmount >  0, "Exchange: ZERO_TOKENS");
            require(_maxTokens >= tokenAmount, "Exchange: EXCESS_SLIPPAGE");

            uint256 lpToMint = (msg.value * totalLP) / ethReserve;
            require(lpToMint > 0, "Exchange: ZERO_LP_MINTED");

            _mint(msg.sender, lpToMint);

            require(
                IERC20(tokenAddress).transferFrom(msg.sender, address(this), tokenAmount),
                "Exchange: TRANSFER_FAILED"
            );

            emit LiquidityAdded(msg.sender, msg.value, tokenAmount, lpToMint);
            return lpToMint;
        }
    }

    /**
     * @notice Burns LP tokens and returns proportional ETH and ERC-20 reserves.
     */
    function removeLiquidity(
        uint256 _lpAmount,
        uint256 _minEth,
        uint256 _minTokens,
        uint256 _deadline
    )
        external
        nonReentrant
        checkDeadline(_deadline)
        returns (uint256 ethAmount, uint256 tokenAmount)
    {
        require(_lpAmount > 0, "Exchange: ZERO_LP_AMOUNT");
        uint256 totalLP = totalSupply();
        require(totalLP > 0, "Exchange: NO_LIQUIDITY");

        uint256 ethBalance = address(this).balance;
        uint256 tokenReserve = getTokenReserve();

        ethAmount = (_lpAmount * ethBalance) / totalLP;
        tokenAmount = (_lpAmount * tokenReserve) / totalLP;

        require(ethAmount >= _minEth, "Exchange: INSUFFICIENT_ETH_OUTPUT");
        require(tokenAmount >= _minTokens, "Exchange: INSUFFICIENT_TOKEN_OUTPUT");

        _burn(msg.sender, _lpAmount);

        (bool ethSuccess, ) = payable(msg.sender).call{value: ethAmount}("");
        require(ethSuccess, "Exchange: ETH_TRANSFER_FAILED");

        require(
            IERC20(tokenAddress).transfer(msg.sender, tokenAmount),
            "Exchange: TOKEN_TRANSFER_FAILED"
        );

        emit LiquidityRemoved(msg.sender, ethAmount, tokenAmount, _lpAmount);
    }

    /**
     * @notice Constant product output calculation with a 0.3% fee (997 / 1000).
     */
    function getAmountOut(
        uint256 inputAmount,
        uint256 inputReserve,
        uint256 outputReserve
    ) public pure returns (uint256) {
        require(inputAmount > 0, "Exchange: ZERO_INPUT");
        require(inputReserve > 0 && outputReserve > 0, "Exchange: EMPTY_RESERVES");

        uint256 inputAmountWithFee = inputAmount * 997;
        uint256 numerator = inputAmountWithFee * outputReserve;
        uint256 denominator = (inputReserve * 1000) + inputAmountWithFee;
        return numerator / denominator;
    }

    /**
     * @notice Swaps ETH sent with the call for ERC-20 tokens.
     */
    function ethToTokenSwap(uint256 _minTokens, uint256 _deadline)
        external
        payable
        nonReentrant
        checkDeadline(_deadline)
    {
        require(msg.value > 0, "Exchange: ZERO_ETH");
        uint256 ethReserve = address(this).balance - msg.value;
        uint256 tokenReserve = getTokenReserve();

        uint256 tokensBought = getAmountOut(msg.value, ethReserve, tokenReserve);
        require(tokensBought >= _minTokens, "Exchange: SLIPPAGE_EXCEEDED");

        require(
            IERC20(tokenAddress).transfer(msg.sender, tokensBought),
            "Exchange: TRANSFER_FAILED"
        );

        emit TokenPurchase(msg.sender, msg.value, tokensBought);
    }

    /**
     * @notice Swaps ERC-20 tokens for ETH.
     */
    function tokenToEthSwap(
        uint256 _tokensSold,
        uint256 _minEth,
        uint256 _deadline
    ) external nonReentrant checkDeadline(_deadline) {
        require(_tokensSold > 0, "Exchange: ZERO_TOKENS");
        uint256 tokenReserve = getTokenReserve();
        uint256 ethReserve = address(this).balance;

        uint256 ethBought = getAmountOut(_tokensSold, tokenReserve, ethReserve);
        require(ethBought >= _minEth, "Exchange: SLIPPAGE_EXCEEDED");

        require(
            IERC20(tokenAddress).transferFrom(msg.sender, address(this), _tokensSold),
            "Exchange: TRANSFER_FAILED"
        );

        (bool ethSuccess, ) = payable(msg.sender).call{value: ethBought}("");
        require(ethSuccess, "Exchange: ETH_TRANSFER_FAILED");

        emit EthPurchase(msg.sender, _tokensSold, ethBought);
    }

    /// @notice Allows direct ETH sends to swap into tokens with no minimum-slippage guarantee.
    receive() external payable nonReentrant {
        require(msg.value > 0, "Exchange: ZERO_ETH");
        uint256 ethReserve = address(this).balance - msg.value;
        uint256 tokenReserve = getTokenReserve();
        require(ethReserve > 0 && tokenReserve > 0, "Exchange: EMPTY_RESERVES");

        uint256 tokensBought = getAmountOut(msg.value, ethReserve, tokenReserve);
        require(tokensBought > 0, "Exchange: ZERO_OUTPUT");

        require(
            IERC20(tokenAddress).transfer(msg.sender, tokensBought),
            "Exchange: TRANSFER_FAILED"
        );

        emit TokenPurchase(msg.sender, msg.value, tokensBought);
    }
}
