// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Initializable} from "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import {AccessControlUpgradeable} from "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import {PausableUpgradeable} from "@openzeppelin/contracts-upgradeable/utils/PausableUpgradeable.sol";
import {ReentrancyGuardUpgradeable} from "@openzeppelin/contracts-upgradeable/utils/ReentrancyGuardUpgradeable.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {IERC20Permit} from "@openzeppelin/contracts/token/ERC20/extensions/IERC20Permit.sol";
import {IVault} from "./interfaces/IVault.sol";
import {RewardMath} from "./libraries/RewardMath.sol";
import {Errors} from "./libraries/Errors.sol";

/// @title VaultV1 — upgradeable staking vault with rewards and EIP-2612 deposits
contract VaultV1 is
    Initializable,
    UUPSUpgradeable,
    AccessControlUpgradeable,
    PausableUpgradeable,
    ReentrancyGuardUpgradeable,
    IVault
{
    using SafeERC20 for IERC20;

    bytes32 public constant PAUSER_ROLE = keccak256("PAUSER_ROLE");
    bytes32 public constant UPGRADER_ROLE = keccak256("UPGRADER_ROLE");
    bytes32 public constant REWARD_MANAGER_ROLE = keccak256("REWARD_MANAGER_ROLE");

    struct UserInfo {
        uint128 balance;
        uint64 lastUpdate;
        uint64 lockUntil;
    }

    IERC20 public stakingToken;
    IERC20 public rewardToken;
    address public timeLock;

    uint256 public aprBps;
    uint256 public totalStaked;
    uint256 public minLockDuration;

    mapping(address => UserInfo) internal _users;
    mapping(address => uint256) internal _accruedRewards;

    event Deposited(address indexed user, uint256 amount);
    event Withdrawn(address indexed user, uint256 amount);
    event RewardsClaimed(address indexed user, uint256 amount);
    event AprUpdated(uint256 aprBps);

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }

    function initialize(
        address admin,
        address stakingToken_,
        address rewardToken_,
        address timeLock_,
        uint256 aprBps_
    ) external initializer {
        if (admin == address(0) || stakingToken_ == address(0) || rewardToken_ == address(0)) {
            revert Errors.ZeroAddress();
        }

        __AccessControl_init();
        __Pausable_init();
        __ReentrancyGuard_init();
        __UUPSUpgradeable_init();

        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        _grantRole(PAUSER_ROLE, admin);
        _grantRole(UPGRADER_ROLE, admin);
        _grantRole(REWARD_MANAGER_ROLE, admin);

        stakingToken = IERC20(stakingToken_);
        rewardToken = IERC20(rewardToken_);
        timeLock = timeLock_;
        aprBps = aprBps_;
        minLockDuration = 7 days;
    }

    function deposit(uint256 amount) external whenNotPaused nonReentrant {
        _deposit(msg.sender, amount);
    }

    function depositWithPermit(
        uint256 amount,
        uint256 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) external whenNotPaused nonReentrant {
        IERC20Permit(address(stakingToken)).permit(msg.sender, address(this), amount, deadline, v, r, s);
        _deposit(msg.sender, amount);
    }

    function _deposit(address user, uint256 amount) internal {
        if (amount == 0) revert Errors.ZeroAmount();

        _accrueRewards(user);

        stakingToken.safeTransferFrom(user, address(this), amount);

        UserInfo storage info = _users[user];
        if (info.lastUpdate == 0) {
            info.lastUpdate = uint64(block.timestamp);
        }
        unchecked {
            info.balance += uint128(amount);
            totalStaked += amount;
        }

        emit Deposited(user, amount);
    }

    function withdraw(uint256 amount) external whenNotPaused nonReentrant {
        if (amount == 0) revert Errors.ZeroAmount();

        UserInfo storage info = _users[msg.sender];
        if (amount > info.balance) revert Errors.InsufficientBalance();

        if (info.lockUntil > 0 && block.timestamp < info.lockUntil) {
            revert Errors.LockStillActive();
        }

        _accrueRewards(msg.sender);

        unchecked {
            info.balance -= uint128(amount);
            totalStaked -= amount;
        }

        stakingToken.safeTransfer(msg.sender, amount);
        emit Withdrawn(msg.sender, amount);
    }

    function setLock(uint256 duration) external {
        if (duration < minLockDuration) revert Errors.ZeroAmount();
        UserInfo storage info = _users[msg.sender];
        if (info.balance == 0) revert Errors.InsufficientBalance();
        info.lockUntil = uint64(block.timestamp + duration);
    }

    function claimRewards() external whenNotPaused nonReentrant {
        _accrueRewards(msg.sender);
        uint256 reward = _accruedRewards[msg.sender];
        if (reward == 0) revert Errors.ZeroAmount();

        _accruedRewards[msg.sender] = 0;
        rewardToken.safeTransfer(msg.sender, reward);
        emit RewardsClaimed(msg.sender, reward);
    }

    function pendingRewards(address user) public view virtual returns (uint256) {
        return _accruedRewards[user] + _pendingAccrual(user);
    }

    function _pendingAccrual(address user) internal view returns (uint256) {
        UserInfo memory info = _users[user];
        if (info.balance == 0 || info.lastUpdate == 0) return 0;

        uint256 timeStaked = block.timestamp - info.lastUpdate;
        return RewardMath.pendingReward(info.balance, timeStaked, aprBps);
    }

    function _accrueRewards(address user) internal {
        uint256 pending = _pendingAccrual(user);
        if (pending > 0) {
            _accruedRewards[user] += pending;
        }
        _users[user].lastUpdate = uint64(block.timestamp);
    }

    function setAprBps(uint256 newAprBps) external onlyRole(REWARD_MANAGER_ROLE) {
        if (newAprBps > 100_000) revert Errors.InvalidAPR();
        aprBps = newAprBps;
        emit AprUpdated(newAprBps);
    }

    function pause() external onlyRole(PAUSER_ROLE) {
        _pause();
    }

    function unpause() external onlyRole(PAUSER_ROLE) {
        _unpause();
    }

    function balanceOf(address user) external view returns (uint256) {
        return _users[user].balance;
    }

    function _authorizeUpgrade(address) internal override onlyRole(UPGRADER_ROLE) {}

    uint256[50] private __gap;
}
