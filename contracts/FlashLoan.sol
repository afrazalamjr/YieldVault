// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {Errors} from "./libraries/Errors.sol";

interface IFlashLoanReceiver {
    function executeOperation(address token, uint256 amount, bytes calldata data) external;
}

/// @title FlashLoan — borrow → execute → repay in one tx
contract FlashLoan {
    using SafeERC20 for IERC20;

    uint256 public constant FEE_BPS = 9; // 0.09%

    IERC20 public immutable token;
    address public immutable feeReceiver;

    event FlashLoan(address indexed borrower, uint256 amount, uint256 fee);

    constructor(address token_, address feeReceiver_) {
        if (token_ == address(0) || feeReceiver_ == address(0)) revert Errors.ZeroAddress();
        token = IERC20(token_);
        feeReceiver = feeReceiver_;
    }

    function flashLoan(uint256 amount, bytes calldata data) external {
        if (amount == 0) revert Errors.ZeroAmount();

        uint256 balanceBefore = token.balanceOf(address(this));
        token.safeTransfer(msg.sender, amount);

        IFlashLoanReceiver(msg.sender).executeOperation(address(token), amount, data);

        uint256 fee;
        unchecked {
            fee = (amount * FEE_BPS) / 10_000;
        }
        uint256 amountOwed = amount + fee;

        token.safeTransferFrom(msg.sender, address(this), amountOwed);

        if (token.balanceOf(address(this)) < balanceBefore + fee) {
            revert Errors.FlashLoanNotRepaid();
        }

        if (fee > 0) {
            token.safeTransfer(feeReceiver, fee);
        }

        emit FlashLoan(msg.sender, amount, fee);
    }
}
