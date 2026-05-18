// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IRewardManager {
    function setAprBps(uint256 newAprBps) external;
    function fundRewards(uint256 amount) external;
    function aprBps() external view returns (uint256);
}
