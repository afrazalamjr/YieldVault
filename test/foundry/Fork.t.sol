// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

/// @notice Fork test template — run with MAINNET_RPC_URL set
/// forge test --match-contract ForkTest -vvv --fork-url $MAINNET_RPC_URL
contract ForkTest is Test {
    address constant WETH = 0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2;

    function setUp() public {
        string memory rpc = vm.envOr("MAINNET_RPC_URL", string(""));
        if (bytes(rpc).length > 0) {
            vm.createSelectFork(rpc);
        }
    }

    function test_fork_weth_supply() public {
        string memory rpc = vm.envOr("MAINNET_RPC_URL", string(""));
        if (bytes(rpc).length == 0) {
            return; // skip when no RPC
        }

        uint256 totalSupply = IERC20(WETH).totalSupply();
        assertGt(totalSupply, 0);
    }
}
