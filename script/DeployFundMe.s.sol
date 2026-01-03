// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {FundMe} from "../src/FundMe.sol";
import {MockV3Aggregator} from "chainlink-brownie-contracts/contracts/src/v0.8/tests/MockV3Aggregator.sol";
import {Script} from "forge-std/Script.sol";
import {HelperConfig} from "./HelperConfig.s.sol";

contract DeployFundMe is Script {
    uint8 private constant DECIMALS = 8;
    int256 private constant INITIAL_PRICE = 2000 * 10 ** 8;

    // Sepolia ETH / USD feed (fallback)
    address private constant SEPOLIA_PRICE_FEED = 0x694AA1769357215DE4FAC081bf1f309aDC325306;

    // Helpers to parse a 0x-prefixed address string into an address.
    function _fromHexChar(uint8 c) internal pure returns (uint8) {
        if (c >= 48 && c <= 57) return c - 48; // 0-9
        if (c >= 65 && c <= 70) return c - 55; // A-F
        if (c >= 97 && c <= 102) return c - 87; // a-f
        revert("Invalid hex char");
    }

    function _parseAddr(string memory _a) internal pure returns (address) {
        bytes memory a = bytes(_a);
        uint256 start = 0;
        if (a.length >= 2 && a[0] == "0" && (a[1] == "x" || a[1] == "X")) start = 2;
        require(a.length >= start + 40, "Invalid address length");
        uint160 result = 0;
        for (uint256 i = start; i < start + 40; i += 2) {
            uint8 hi = _fromHexChar(uint8(a[i]));
            uint8 lo = _fromHexChar(uint8(a[i + 1]));
            result = (result << 8) | uint160(uint8(hi * 16 + lo));
        }
        return address(result);
    }

    /// @notice Deploys FundMe using an explicit env override (address(0) to skip)
    function runWithEnv(address envPriceFeed) public returns (FundMe) {
        vm.startBroadcast();

        // Create the helper config (contains per-network defaults)
        HelperConfig helper = new HelperConfig();

        HelperConfig.NetworkConfig memory networkConfig = helper.getConfig(envPriceFeed);
        address priceFeedAddress = networkConfig.priceFeed;

        // As a final safety, if still zero, fallback to a known testnet address
        if (priceFeedAddress == address(0)) {
            priceFeedAddress = SEPOLIA_PRICE_FEED;
        }

        // Deploy FundMe with the resolved price feed
        FundMe fundMe = new FundMe(priceFeedAddress);

        vm.stopBroadcast();
        return fundMe;
    }

    /// @notice Default run used by tests and simple flows. Does NOT read envs.
    function run() public returns (FundMe) {
        return runWithEnv(address(0));
    }
}