// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {ITimeLock} from "./interfaces/ITimeLock.sol";
import {Errors} from "./libraries/Errors.sol";

/// @title TimeLock — lock stakes with early-exit penalty
contract TimeLock is ITimeLock {
    using SafeERC20 for IERC20;

    IERC20 public immutable stakingToken;
    address public immutable vault;

    /// @dev penalty in basis points (e.g. 500 = 5%)
    uint256 public immutable earlyExitPenaltyBps;
    address public immutable penaltyReceiver;

    mapping(address => Lock) private _locks;

    event Locked(address indexed user, uint256 amount, uint256 unlockTime);
    event Unlocked(address indexed user, uint256 amount, uint256 penalty);
    event LockExtended(address indexed user, uint256 newUnlockTime);

    constructor(
        address stakingToken_,
        address vault_,
        uint256 penaltyBps_,
        address penaltyReceiver_
    ) {
        if (stakingToken_ == address(0) || vault_ == address(0) || penaltyReceiver_ == address(0)) {
            revert Errors.ZeroAddress();
        }
        if (penaltyBps_ > 5_000) revert Errors.PenaltyTooHigh();

        stakingToken = IERC20(stakingToken_);
        vault = vault_;
        earlyExitPenaltyBps = penaltyBps_;
        penaltyReceiver = penaltyReceiver_;
    }

    modifier onlyVault() {
        if (msg.sender != vault) revert Errors.Unauthorized();
        _;
    }

    function lockTokens(uint256 amount, uint256 duration) external onlyVault {
        if (amount == 0 || duration == 0) revert Errors.ZeroAmount();

        Lock storage lock = _locks[msg.sender];
        if (lock.amount > 0) revert Errors.AlreadyLocked();

        uint64 unlockTime = uint64(block.timestamp + duration);
        lock.amount = uint128(amount);
        lock.unlockTime = unlockTime;
        lock.lockDuration = uint64(duration);

        emit Locked(msg.sender, amount, unlockTime);
    }

    function unlockTokens() external {
        Lock storage lock = _locks[msg.sender];
        if (lock.amount == 0) revert Errors.NotLocked();

        uint256 amount = lock.amount;
        uint256 penalty;

        if (block.timestamp < lock.unlockTime) {
            penalty = (amount * earlyExitPenaltyBps) / 10_000;
            uint256 toUser = amount - penalty;
            delete _locks[msg.sender];
            stakingToken.safeTransfer(penaltyReceiver, penalty);
            stakingToken.safeTransfer(msg.sender, toUser);
            emit Unlocked(msg.sender, toUser, penalty);
        } else {
            delete _locks[msg.sender];
            stakingToken.safeTransfer(msg.sender, amount);
            emit Unlocked(msg.sender, amount, 0);
        }
    }

    function extendLock(uint256 extraDuration) external {
        if (extraDuration == 0) revert Errors.ZeroAmount();
        Lock storage lock = _locks[msg.sender];
        if (lock.amount == 0) revert Errors.NotLocked();

        lock.unlockTime = uint64(lock.unlockTime + extraDuration);
        lock.lockDuration = uint64(lock.lockDuration + extraDuration);
        emit LockExtended(msg.sender, lock.unlockTime);
    }

    function getLock(address user) external view returns (Lock memory) {
        return _locks[user];
    }

    /// @dev Called by vault when user withdraws after lock expires
    function releaseOnWithdraw(address user, uint256 amount) external onlyVault {
        Lock storage lock = _locks[user];
        if (lock.amount == 0) return;
        if (block.timestamp < lock.unlockTime) revert Errors.LockNotExpired();
        if (amount > lock.amount) revert Errors.InsufficientBalance();
        lock.amount = uint128(lock.amount - amount);
    }
}
