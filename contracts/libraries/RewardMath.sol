// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title RewardMath — reward = stakeAmount × timeStaked × APR / (365 days × 1e18)
library RewardMath {
    uint256 internal constant SECONDS_PER_YEAR = 365 days;
    uint256 internal constant PRECISION = 1e18;

    function pendingReward(
        uint256 stakeAmount,
        uint256 timeStaked,
        uint256 aprBps
    ) internal pure returns (uint256) {
        if (stakeAmount == 0 || timeStaked == 0) return 0;
        // aprBps: 10000 = 100%
        unchecked {
            return (stakeAmount * timeStaked * aprBps) / (SECONDS_PER_YEAR * 10_000);
        }
    }
}
