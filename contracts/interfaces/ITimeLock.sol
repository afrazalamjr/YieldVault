// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface ITimeLock {
    struct Lock {
        uint128 amount;
        uint64 unlockTime;
        uint64 lockDuration;
    }

    function lockTokens(uint256 amount, uint256 duration) external;
    function unlockTokens() external;
    function extendLock(uint256 extraDuration) external;
    function getLock(address user) external view returns (Lock memory);
}
