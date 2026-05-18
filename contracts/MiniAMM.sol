// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {IMiniAMM} from "./interfaces/IMiniAMM.sol";
import {Errors} from "./libraries/Errors.sol";

/// @title MiniAMM — constant-product AMM (x * y = k)
contract MiniAMM is ERC20, IMiniAMM {
    using SafeERC20 for IERC20;

    IERC20 public immutable tokenA;
    IERC20 public immutable tokenB;

    uint256 public reserveA;
    uint256 public reserveB;

    uint256 public constant FEE_BPS = 30; // 0.3%

    event Swap(address indexed sender, address tokenIn, uint256 amountIn, uint256 amountOut);
    event LiquidityAdded(address indexed provider, uint256 amountA, uint256 amountB, uint256 liquidity);
    event LiquidityRemoved(address indexed provider, uint256 amountA, uint256 amountB, uint256 liquidity);

    constructor(address tokenA_, address tokenB_) ERC20("MiniVault LP", "mvLP") {
        if (tokenA_ == address(0) || tokenB_ == address(0)) revert Errors.ZeroAddress();
        tokenA = IERC20(tokenA_);
        tokenB = IERC20(tokenB_);
    }

    function getReserves() external view returns (uint256, uint256) {
        return (reserveA, reserveB);
    }

    function swap(address tokenIn, address tokenOut, uint256 amountIn, uint256 minOut)
        external
        returns (uint256 amountOut)
    {
        if (amountIn == 0) revert Errors.ZeroAmount();

        bool aToB = tokenIn == address(tokenA) && tokenOut == address(tokenB);
        bool bToA = tokenIn == address(tokenB) && tokenOut == address(tokenA);
        if (!aToB && !bToA) revert Errors.Unauthorized();

        IERC20(tokenIn).safeTransferFrom(msg.sender, address(this), amountIn);

        uint256 amountInWithFee;
        unchecked {
            amountInWithFee = (amountIn * (10_000 - FEE_BPS)) / 10_000;
        }

        if (aToB) {
            amountOut = _getAmountOut(amountInWithFee, reserveA, reserveB);
            if (amountOut < minOut) revert Errors.SlippageExceeded();
            reserveA += amountIn;
            reserveB -= amountOut;
            tokenB.safeTransfer(msg.sender, amountOut);
        } else {
            amountOut = _getAmountOut(amountInWithFee, reserveB, reserveA);
            if (amountOut < minOut) revert Errors.SlippageExceeded();
            reserveB += amountIn;
            reserveA -= amountOut;
            tokenA.safeTransfer(msg.sender, amountOut);
        }

        emit Swap(msg.sender, tokenIn, amountIn, amountOut);
    }

    function addLiquidity(uint256 amountA, uint256 amountB) external returns (uint256 liquidity) {
        if (amountA == 0 || amountB == 0) revert Errors.ZeroAmount();

        tokenA.safeTransferFrom(msg.sender, address(this), amountA);
        tokenB.safeTransferFrom(msg.sender, address(this), amountB);

        uint256 _totalSupply = totalSupply();
        if (_totalSupply == 0) {
            liquidity = _sqrt(amountA * amountB);
        } else {
            liquidity = _min((amountA * _totalSupply) / reserveA, (amountB * _totalSupply) / reserveB);
        }
        if (liquidity == 0) revert Errors.InsufficientLiquidity();

        reserveA += amountA;
        reserveB += amountB;
        _mint(msg.sender, liquidity);

        emit LiquidityAdded(msg.sender, amountA, amountB, liquidity);
    }

    function removeLiquidity(uint256 liquidity) external returns (uint256 amountA, uint256 amountB) {
        if (liquidity == 0) revert Errors.ZeroAmount();

        uint256 _totalSupply = totalSupply();
        amountA = (liquidity * reserveA) / _totalSupply;
        amountB = (liquidity * reserveB) / _totalSupply;

        reserveA -= amountA;
        reserveB -= amountB;
        _burn(msg.sender, liquidity);

        tokenA.safeTransfer(msg.sender, amountA);
        tokenB.safeTransfer(msg.sender, amountB);

        emit LiquidityRemoved(msg.sender, amountA, amountB, liquidity);
    }

    function _getAmountOut(uint256 amountIn, uint256 reserveIn, uint256 reserveOut)
        internal
        pure
        returns (uint256)
    {
        if (reserveIn == 0 || reserveOut == 0) revert Errors.InsufficientLiquidity();
        uint256 numerator = amountIn * reserveOut;
        uint256 denominator = reserveIn + amountIn;
        return numerator / denominator;
    }

    function _sqrt(uint256 y) internal pure returns (uint256 z) {
        if (y == 0) return 0;
        z = y;
        uint256 x = (y / 2) + 1;
        while (x < z) {
            z = x;
            x = (y / x + x) / 2;
        }
    }

    function _min(uint256 a, uint256 b) internal pure returns (uint256) {
        return a < b ? a : b;
    }
}
