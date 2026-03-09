// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {CrowdFund} from "../src/CrowdFund.sol";

contract DeployCrowdFund is Script {
    function run() external returns (CrowdFund fund) {
        uint256 deployerKey = vm.envOr(
            "PRIVATE_KEY",
            uint256(0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80)
        );

        address deployer = vm.addr(deployerKey);

        console.log("=========================================");
        console.log("  Deploying CrowdFund");
        console.log("=========================================");
        console.log("  Deployer  :", deployer);
        console.log("  Chain ID  :", block.chainid);
        console.log("  Balance   :", deployer.balance / 1e18, "ETH");

        vm.startBroadcast(deployerKey);

        fund = new CrowdFund();

        vm.stopBroadcast();

        console.log("=========================================");
        console.log("  Deployment Successful!");
        console.log("  Contract  :", address(fund));
        console.log("  Owner     :", deployer);
        console.log("=========================================");
    }
}
