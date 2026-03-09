// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title CrowdFund
/// @notice A decentralized crowdfunding contract
contract CrowdFund {
    /* =============================================================
                            STEP 1 - Struct
    ============================================================= */
    struct Campaign {
        address owner;
        uint256 goal;
        uint256 pledged;
        uint256 startAt;
        uint256 endAt;
        bool claimed;
    }

    /* =============================================================
                            STEP 2 - State Variables
    ============================================================= */
    uint256 public campaignCount;

    mapping(uint256 => Campaign) public campaigns;

    mapping(uint256 => mapping(address => uint256)) public pledgedAmount;

    /* =============================================================
                            Events
    ============================================================= */
    event CampaignCreated(uint256 indexed id, address indexed owner, uint256 goal, uint256 endAt);
    event Pledged(uint256 indexed id, address indexed pledger, uint256 amount);
    event Claimed(uint256 indexed id, uint256 amount);
    event Refunded(uint256 indexed id, address indexed pledger, uint256 amount);

    /* =============================================================
                            STEP 3 - create()
    ============================================================= */
    function create(uint256 goal, uint256 duration) external {
        require(goal > 0, "Goal must be > 0");
        require(duration > 0, "Duration must be > 0");

        campaignCount++;

        campaigns[campaignCount] = Campaign({
            owner: msg.sender,
            goal: goal,
            pledged: 0,
            startAt: block.timestamp,
            endAt: block.timestamp + duration,
            claimed: false
        });

        emit CampaignCreated(campaignCount, msg.sender, goal, block.timestamp + duration);
    }

    /* =============================================================
                            STEP 4 - pledge()
    ============================================================= */
    function pledge(uint256 campaignId) external payable {
        Campaign storage campaign = campaigns[campaignId];
        require(campaignId > 0 && campaignId <= campaignCount, "Campaign does not exist");
        require(block.timestamp >= campaign.startAt, "Campaign not started");
        require(block.timestamp <= campaign.endAt, "Campaign has ended");
        require(msg.value > 0, "Must pledge > 0");

        campaign.pledged += msg.value;
        pledgedAmount[campaignId][msg.sender] += msg.value;

        emit Pledged(campaignId, msg.sender, msg.value);
    }

    /* =============================================================
                            STEP 5 - claim()
    ============================================================= */
    function claim(uint256 campaignId) external {
        Campaign storage campaign = campaigns[campaignId];
        require(msg.sender == campaign.owner, "Not campaign owner");
        require(block.timestamp > campaign.endAt, "Campaign not ended yet");
        require(campaign.pledged >= campaign.goal, "Goal not reached");
        require(!campaign.claimed, "Already claimed");

        campaign.claimed = true;

        (bool success, ) = payable(campaign.owner).call{value: campaign.pledged}("");
        require(success, "Transfer failed");

        emit Claimed(campaignId, campaign.pledged);
    }

    /* =============================================================
                            STEP 6 - refund()
    ============================================================= */
    function refund(uint256 campaignId) external {
        Campaign storage campaign = campaigns[campaignId];
        require(block.timestamp > campaign.endAt, "Campaign not ended yet");
        require(campaign.pledged < campaign.goal, "Goal was reached, no refund");

        uint256 amount = pledgedAmount[campaignId][msg.sender];
        require(amount > 0, "Nothing to refund");

        pledgedAmount[campaignId][msg.sender] = 0;

        (bool success, ) = payable(msg.sender).call{value: amount}("");
        require(success, "Refund failed");

        emit Refunded(campaignId, msg.sender, amount);
    }

    /* =============================================================
                            View Functions
    ============================================================= */
    function getCampaign(uint256 campaignId) external view returns (Campaign memory) {
        return campaigns[campaignId];
    }
}
