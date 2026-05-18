// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IMiniToken {
    function mint(address to, uint256 amount) external;
    function burn(uint256 amount) external;
    function burnFrom(address from, uint256 amount) external;
}
