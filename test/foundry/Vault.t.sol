// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {MiniToken} from "../../contracts/MiniToken.sol";
import {VaultV1} from "../../contracts/VaultV1.sol";
import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";

contract VaultTest is Test {
    MiniToken staking;
    MiniToken reward;
    VaultV1 vaultImpl;
    VaultV1 vault;

    address admin = makeAddr("admin");
    address user = makeAddr("user");

    function setUp() public {
        vm.startPrank(admin);
        staking = new MiniToken("STK", "STK", admin);
        reward = new MiniToken("RWD", "RWD", admin);
        vaultImpl = new VaultV1();

        bytes memory initData = abi.encodeCall(
            VaultV1.initialize,
            (admin, address(staking), address(reward), address(0), 1000)
        );
        ERC1967Proxy proxy = new ERC1967Proxy(address(vaultImpl), initData);
        vault = VaultV1(address(proxy));

        staking.mint(user, 10_000 ether);
        reward.mint(address(vault), 1_000_000 ether);
        vm.stopPrank();

        vm.prank(user);
        staking.approve(address(vault), type(uint256).max);
    }

    function test_deposit() public {
        vm.prank(user);
        vault.deposit(1000 ether);
        assertEq(vault.balanceOf(user), 1000 ether);
        assertEq(vault.totalStaked(), 1000 ether);
    }

    function testFuzz_deposit(uint128 amount) public {
        amount = uint128(bound(amount, 1, 10_000 ether));
        vm.prank(user);
        vault.deposit(amount);
        assertEq(vault.balanceOf(user), amount);
    }

    function test_rewards_accrue() public {
        vm.prank(user);
        vault.deposit(1000 ether);

        vm.warp(block.timestamp + 365 days);
        uint256 pending = vault.pendingRewards(user);
        assertGt(pending, 0);
    }
}
