// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {CrowdFund} from "../src/CrowdFund.sol";

contract CrowdFundTest is Test {
    CrowdFund public fund;

    // Events (redeclared for vm.expectEmit)
    event CampaignCreated(uint256 indexed id, address indexed owner, uint256 goal, uint256 endAt);
    event Pledged(uint256 indexed id, address indexed pledger, uint256 amount);
    event Claimed(uint256 indexed id, uint256 amount);
    event Refunded(uint256 indexed id, address indexed pledger, uint256 amount);

    address public owner;
    address public alice;
    address public bob;

    uint256 constant GOAL     = 5 ether;
    uint256 constant DURATION = 7 days;

    function setUp() public {
        owner = makeAddr("owner");
        alice = makeAddr("alice");
        bob   = makeAddr("bob");

        vm.deal(alice, 10 ether);
        vm.deal(bob,   10 ether);

        vm.prank(owner);
        fund = new CrowdFund();
    }

    // ─────────────────────────────────────────────────────────────
    //  create()
    // ─────────────────────────────────────────────────────────────

    function test_CreateCampaign() public {
        vm.prank(owner);
        fund.create(GOAL, DURATION);

        CrowdFund.Campaign memory c = fund.getCampaign(1);
        assertEq(c.owner,   owner);
        assertEq(c.goal,    GOAL);
        assertEq(c.pledged, 0);
        assertEq(c.endAt,   block.timestamp + DURATION);
        assertEq(c.claimed, false);
        assertEq(fund.campaignCount(), 1);
    }

    function test_CreateEmitsEvent() public {
        vm.expectEmit(true, true, false, true);
        emit CampaignCreated(1, owner, GOAL, block.timestamp + DURATION);

        vm.prank(owner);
        fund.create(GOAL, DURATION);
    }

    function test_CreateZeroGoalReverts() public {
        vm.expectRevert("Goal must be > 0");
        vm.prank(owner);
        fund.create(0, DURATION);
    }

    function test_CreateZeroDurationReverts() public {
        vm.expectRevert("Duration must be > 0");
        vm.prank(owner);
        fund.create(GOAL, 0);
    }

    function test_MultipleCreateIncrementCount() public {
        vm.startPrank(owner);
        fund.create(GOAL, DURATION);
        fund.create(GOAL, DURATION);
        fund.create(GOAL, DURATION);
        vm.stopPrank();

        assertEq(fund.campaignCount(), 3);
    }

    // ─────────────────────────────────────────────────────────────
    //  pledge()
    // ─────────────────────────────────────────────────────────────

    function test_PledgeUpdatesCampaign() public {
        vm.prank(owner);
        fund.create(GOAL, DURATION);

        vm.prank(alice);
        fund.pledge{value: 1 ether}(1);

        CrowdFund.Campaign memory c = fund.getCampaign(1);
        assertEq(c.pledged, 1 ether);
        assertEq(fund.pledgedAmount(1, alice), 1 ether);
    }

    function test_PledgeEmitsEvent() public {
        vm.prank(owner);
        fund.create(GOAL, DURATION);

        vm.expectEmit(true, true, false, true);
        emit Pledged(1, alice, 1 ether);

        vm.prank(alice);
        fund.pledge{value: 1 ether}(1);
    }

    function test_PledgeAfterEndReverts() public {
        vm.prank(owner);
        fund.create(GOAL, DURATION);

        vm.warp(block.timestamp + DURATION + 1);

        vm.expectRevert("Campaign has ended");
        vm.prank(alice);
        fund.pledge{value: 1 ether}(1);
    }

    function test_PledgeZeroReverts() public {
        vm.prank(owner);
        fund.create(GOAL, DURATION);

        vm.expectRevert("Must pledge > 0");
        vm.prank(alice);
        fund.pledge{value: 0}(1);
    }

    function test_MultiplePledgesAccumulate() public {
        vm.prank(owner);
        fund.create(GOAL, DURATION);

        vm.prank(alice);
        fund.pledge{value: 2 ether}(1);

        vm.prank(bob);
        fund.pledge{value: 3 ether}(1);

        assertEq(fund.getCampaign(1).pledged, 5 ether);
    }

    // ─────────────────────────────────────────────────────────────
    //  claim()
    // ─────────────────────────────────────────────────────────────

    function test_ClaimSendsEthToOwner() public {
        vm.prank(owner);
        fund.create(GOAL, DURATION);

        vm.prank(alice);
        fund.pledge{value: 5 ether}(1);

        vm.warp(block.timestamp + DURATION + 1);

        uint256 ownerBefore = owner.balance;

        vm.prank(owner);
        fund.claim(1);

        assertEq(owner.balance, ownerBefore + 5 ether);
        assertEq(fund.getCampaign(1).claimed, true);
    }

    function test_ClaimEmitsEvent() public {
        vm.prank(owner);
        fund.create(GOAL, DURATION);

        vm.prank(alice);
        fund.pledge{value: 5 ether}(1);

        vm.warp(block.timestamp + DURATION + 1);

        vm.expectEmit(true, false, false, true);
        emit Claimed(1, 5 ether);

        vm.prank(owner);
        fund.claim(1);
    }

    function test_ClaimBeforeEndReverts() public {
        vm.prank(owner);
        fund.create(GOAL, DURATION);

        vm.prank(alice);
        fund.pledge{value: 5 ether}(1);

        vm.expectRevert("Campaign not ended yet");
        vm.prank(owner);
        fund.claim(1);
    }

    function test_ClaimGoalNotReachedReverts() public {
        vm.prank(owner);
        fund.create(GOAL, DURATION);

        vm.prank(alice);
        fund.pledge{value: 1 ether}(1);

        vm.warp(block.timestamp + DURATION + 1);

        vm.expectRevert("Goal not reached");
        vm.prank(owner);
        fund.claim(1);
    }

    function test_ClaimNonOwnerReverts() public {
        vm.prank(owner);
        fund.create(GOAL, DURATION);

        vm.prank(alice);
        fund.pledge{value: 5 ether}(1);

        vm.warp(block.timestamp + DURATION + 1);

        vm.expectRevert("Not campaign owner");
        vm.prank(alice);
        fund.claim(1);
    }

    function test_ClaimTwiceReverts() public {
        vm.prank(owner);
        fund.create(GOAL, DURATION);

        vm.prank(alice);
        fund.pledge{value: 5 ether}(1);

        vm.warp(block.timestamp + DURATION + 1);

        vm.prank(owner);
        fund.claim(1);

        vm.expectRevert("Already claimed");
        vm.prank(owner);
        fund.claim(1);
    }

    // ─────────────────────────────────────────────────────────────
    //  refund()
    // ─────────────────────────────────────────────────────────────

    function test_RefundReturnsEth() public {
        vm.prank(owner);
        fund.create(GOAL, DURATION);

        vm.prank(alice);
        fund.pledge{value: 1 ether}(1);

        vm.warp(block.timestamp + DURATION + 1);

        uint256 aliceBefore = alice.balance;

        vm.prank(alice);
        fund.refund(1);

        assertEq(alice.balance, aliceBefore + 1 ether);
        assertEq(fund.pledgedAmount(1, alice), 0);
    }

    function test_RefundEmitsEvent() public {
        vm.prank(owner);
        fund.create(GOAL, DURATION);

        vm.prank(alice);
        fund.pledge{value: 1 ether}(1);

        vm.warp(block.timestamp + DURATION + 1);

        vm.expectEmit(true, true, false, true);
        emit Refunded(1, alice, 1 ether);

        vm.prank(alice);
        fund.refund(1);
    }

    function test_RefundWhenGoalReachedReverts() public {
        vm.prank(owner);
        fund.create(GOAL, DURATION);

        vm.prank(alice);
        fund.pledge{value: 5 ether}(1);

        vm.warp(block.timestamp + DURATION + 1);

        vm.expectRevert("Goal was reached, no refund");
        vm.prank(alice);
        fund.refund(1);
    }

    function test_RefundBeforeEndReverts() public {
        vm.prank(owner);
        fund.create(GOAL, DURATION);

        vm.prank(alice);
        fund.pledge{value: 1 ether}(1);

        vm.expectRevert("Campaign not ended yet");
        vm.prank(alice);
        fund.refund(1);
    }

    function test_RefundNothingToRefundReverts() public {
        vm.prank(owner);
        fund.create(GOAL, DURATION);

        vm.warp(block.timestamp + DURATION + 1);

        vm.expectRevert("Nothing to refund");
        vm.prank(alice);
        fund.refund(1);
    }

    // ─────────────────────────────────────────────────────────────
    //  BONUS: Multiple users
    // ─────────────────────────────────────────────────────────────

    function test_MultipleUsersRefund() public {
        vm.prank(owner);
        fund.create(GOAL, DURATION);

        vm.prank(alice);
        fund.pledge{value: 1 ether}(1);

        vm.prank(bob);
        fund.pledge{value: 2 ether}(1);

        vm.warp(block.timestamp + DURATION + 1);

        uint256 aliceBefore = alice.balance;
        uint256 bobBefore   = bob.balance;

        vm.prank(alice);
        fund.refund(1);

        vm.prank(bob);
        fund.refund(1);

        assertEq(alice.balance, aliceBefore + 1 ether);
        assertEq(bob.balance,   bobBefore   + 2 ether);
    }

    // ─────────────────────────────────────────────────────────────
    //  Fuzz
    // ─────────────────────────────────────────────────────────────

    function testFuzz_PledgeTracksAmount(uint256 amount) public {
        amount = bound(amount, 1, 5 ether);
        vm.deal(alice, amount);

        vm.prank(owner);
        fund.create(GOAL, DURATION);

        vm.prank(alice);
        fund.pledge{value: amount}(1);

        assertEq(fund.pledgedAmount(1, alice), amount);
        assertEq(fund.getCampaign(1).pledged,  amount);
    }
}
