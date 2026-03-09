# 🏗️ CrowdFund — Foundry Smart Contract

A decentralized crowdfunding contract built with Foundry.

## Features
- Create campaigns with a goal and duration
- Pledge ETH to campaigns
- Owner claims funds if goal is reached
- Pledgers get refunds if goal is not reached
- Full event emission for all actions

## Setup & Run (exact commands)

```bash
# 1. Extract zip, enter folder
cd crowd-fund

# 2. Init & install forge-std
forge init --force
forge install foundry-rs/forge-std

# 3. Copy your files into place (if needed)
# src/CrowdFund.sol, test/CrowdFund.t.sol, script/DeployCrowdFund.s.sol

# 4. Run tests (screenshot this)
forge test -v

# 5. Terminal 1: start local chain
anvil

# 6. Terminal 2: deploy
forge script script/DeployCrowdFund.s.sol:DeployCrowdFund \
  --rpc-url http://127.0.0.1:8545 \
  --broadcast -vvvv
```

## Contract Interface
- `create(uint256 goal, uint256 duration)` — create a campaign
- `pledge(uint256 campaignId)` — pledge ETH (payable)
- `claim(uint256 campaignId)` — owner claims if goal reached
- `refund(uint256 campaignId)` — get refund if goal not reached
- `getCampaign(uint256 campaignId)` — view campaign details
