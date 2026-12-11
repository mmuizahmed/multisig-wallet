// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {MultiSigWallet} from "../src/MultiSigWallet.sol";

contract MultiSigWalletTest is Test {
    MultiSigWallet wallet;
    address owner1 = makeAddr("owner1");
    address owner2 = makeAddr("owner2");
    address owner3 = makeAddr("owner3");
    address receiver = makeAddr("receiver");
    address outsider = makeAddr("outsider");

    function setUp() public {
        address[] memory owners = new address[](3);
        owners[0] = owner1;
        owners[1] = owner2;
        owners[2] = owner3;
        wallet = new MultiSigWallet(owners);

        vm.deal(address(wallet), 10 ether);
    }

    function testOneApprovalIsNotEnough() public {
        vm.prank(owner1);
        uint256 txId = wallet.submit(receiver, 1 ether);

        vm.prank(owner1);
        wallet.approve(txId);

        vm.prank(owner1);
        vm.expectRevert("not enough approvals");
        wallet.execute(txId);
    }

    function testTwoApprovalsExecutesAndPays() public {
        vm.prank(owner1);
        uint256 txId = wallet.submit(receiver, 1 ether);

        vm.prank(owner1);
        wallet.approve(txId);
        vm.prank(owner2);
        wallet.approve(txId);

        vm.prank(owner3);
        wallet.execute(txId);

        assertEq(receiver.balance, 1 ether);
        assertEq(address(wallet).balance, 9 ether);
    }

    function testCannotExecuteTwice() public {
        vm.prank(owner1);
        uint256 txId = wallet.submit(receiver, 1 ether);
        vm.prank(owner1);
        wallet.approve(txId);
        vm.prank(owner2);
        wallet.approve(txId);
        vm.prank(owner1);
        wallet.execute(txId);

        vm.prank(owner1);
        vm.expectRevert("already executed");
        wallet.execute(txId);
        assertEq(receiver.balance, 1 ether);
    }

    function testNonOwnerCannotSubmitOrApprove() public {
        vm.prank(outsider);
        vm.expectRevert("not an owner");
        wallet.submit(receiver, 1 ether);

        vm.prank(owner1);
        uint256 txId = wallet.submit(receiver, 1 ether);

        vm.prank(outsider);
        vm.expectRevert("not an owner");
        wallet.approve(txId);
    }
}
