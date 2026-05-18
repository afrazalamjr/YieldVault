// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {VaultV1} from "./VaultV1.sol";
import {RewardMath} from "./libraries/RewardMath.sol";
import {Errors} from "./libraries/Errors.sol";

/// @title VaultV2 — loyalty bonus multiplier for long-term stakers
contract VaultV2 is VaultV1 {
    uint256 public bonusMultiplierBps;
    uint256 public loyaltyThreshold;

    event BonusConfigUpdated(uint256 multiplierBps, uint256 threshold);

    function initializeV2(uint256 bonusBps, uint256 thresholdSeconds) external reinitializer(2) {
        if (bonusBps > 50_000) revert Errors.InvalidAPR();
        bonusMultiplierBps = bonusBps == 0 ? 10_000 : bonusBps;
        loyaltyThreshold = thresholdSeconds;
        emit BonusConfigUpdated(bonusMultiplierBps, thresholdSeconds);
    }

    function pendingRewards(address user) public view override returns (uint256) {
        uint256 baseAccrued = _accruedRewards[user];
        UserInfo memory info = _users[user];
        if (info.balance == 0 || info.lastUpdate == 0) {
            return baseAccrued;
        }

        uint256 timeStaked = block.timestamp - info.lastUpdate;
        uint256 basePending = RewardMath.pendingReward(info.balance, timeStaked, aprBps);

        if (loyaltyThreshold > 0 && timeStaked >= loyaltyThreshold && bonusMultiplierBps > 10_000) {
            unchecked {
                basePending = (basePending * bonusMultiplierBps) / 10_000;
            }
        }

        return baseAccrued + basePending;
    }

    uint256[48] private __gapV2;
}
