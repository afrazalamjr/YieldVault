// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {IRewardManager} from "./interfaces/IRewardManager.sol";
import {Errors} from "./libraries/Errors.sol";

/// @title RewardManager — APR config and reward token funding
contract RewardManager is AccessControl, IRewardManager {
    using SafeERC20 for IERC20;

    bytes32 public constant REWARD_MANAGER_ROLE = keccak256("REWARD_MANAGER_ROLE");

    IERC20 public immutable rewardToken;
    uint256 public aprBps;

    event AprUpdated(uint256 oldApr, uint256 newApr);
    event RewardsFunded(address indexed from, uint256 amount);

    constructor(address rewardToken_, address admin, uint256 initialAprBps) {
        if (rewardToken_ == address(0) || admin == address(0)) revert Errors.ZeroAddress();
        if (initialAprBps > 100_000) revert Errors.InvalidAPR(); // max 1000%

        rewardToken = IERC20(rewardToken_);
        aprBps = initialAprBps;

        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        _grantRole(REWARD_MANAGER_ROLE, admin);
    }

    function setAprBps(uint256 newAprBps) external onlyRole(REWARD_MANAGER_ROLE) {
        if (newAprBps > 100_000) revert Errors.InvalidAPR();
        uint256 old = aprBps;
        aprBps = newAprBps;
        emit AprUpdated(old, newAprBps);
    }

    function fundRewards(uint256 amount) external {
        if (amount == 0) revert Errors.ZeroAmount();
        rewardToken.safeTransferFrom(msg.sender, address(this), amount);
        emit RewardsFunded(msg.sender, amount);
    }

    function withdrawExcess(address to, uint256 amount) external onlyRole(DEFAULT_ADMIN_ROLE) {
        if (to == address(0)) revert Errors.ZeroAddress();
        rewardToken.safeTransfer(to, amount);
    }
}
