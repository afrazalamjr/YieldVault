// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IMiniAMM {
    function swap(address tokenIn, address tokenOut, uint256 amountIn, uint256 minOut) external returns (uint256);
    function addLiquidity(uint256 amountA, uint256 amountB) external returns (uint256 liquidity);
    function removeLiquidity(uint256 liquidity) external returns (uint256 amountA, uint256 amountB);
    function getReserves() external view returns (uint256 reserveA, uint256 reserveB);
}
