// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

library Errors {
    error ZeroAddress();
    error ZeroAmount();
    error InsufficientBalance();
    error InsufficientAllowance();
    error LockNotExpired();
    error LockStillActive();
    error AlreadyLocked();
    error NotLocked();
    error PenaltyTooHigh();
    error Unauthorized();
    error Paused();
    error InvalidAPR();
    error SlippageExceeded();
    error FlashLoanNotRepaid();
    error InsufficientLiquidity();
}
