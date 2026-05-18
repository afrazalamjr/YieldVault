// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {MiniToken} from "../../contracts/MiniToken.sol";
import {MiniAMM} from "../../contracts/MiniAMM.sol";

contract MiniAMMTest is Test {
    MiniToken tokenA;
    MiniToken tokenB;
    MiniAMM amm;

    address admin = makeAddr("admin");

    function setUp() public {
        vm.startPrank(admin);
        tokenA = new MiniToken("A", "A", admin);
        tokenB = new MiniToken("B", "B", admin);
        amm = new MiniAMM(address(tokenA), address(tokenB));

        tokenA.mint(admin, 100_000 ether);
        tokenB.mint(admin, 100_000 ether);
        tokenA.approve(address(amm), type(uint256).max);
        tokenB.approve(address(amm), type(uint256).max);
        amm.addLiquidity(1000 ether, 1000 ether);
        vm.stopPrank();
    }

    function test_swap() public {
        address trader = makeAddr("trader");
        tokenA.mint(trader, 100 ether);
        vm.prank(trader);
        tokenA.approve(address(amm), type(uint256).max);

        uint256 before = tokenB.balanceOf(trader);
        vm.prank(trader);
        amm.swap(address(tokenA), address(tokenB), 10 ether, 0);
        assertGt(tokenB.balanceOf(trader), before);
    }

    function testFuzz_swapAmount(uint96 amountIn) public {
        amountIn = uint96(bound(amountIn, 1 ether, 50 ether));
        address trader = makeAddr("trader");
        tokenA.mint(trader, amountIn);
        vm.startPrank(trader);
        tokenA.approve(address(amm), type(uint256).max);
        amm.swap(address(tokenA), address(tokenB), amountIn, 0);
        vm.stopPrank();
        assertGt(tokenB.balanceOf(trader), 0);
    }
}
