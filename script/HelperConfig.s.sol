// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {MockV3Aggregator} from "chainlink-brownie-contracts/contracts/src/v0.8/tests/MockV3Aggregator.sol";
import {Script} from "forge-std/Script.sol";

/**
 * @title HelperConfig
 * @dev A small, robust helper to provide per-network price feed configuration.
 * - Avoids reading env vars in the constructor (safer across Foundry versions).
 * - Deploy scripts should pass an env override address into `getConfig` if desired.
 *
 * Usage (in a deploy script):
 *   address envPriceFeed = vm.envOrAddress("PRICE_FEED", address(0));
 *   HelperConfig helper = new HelperConfig();
 *   HelperConfig.NetworkConfig memory config = helper.getConfig(envPriceFeed);
 *   address priceFeedToUse = config.priceFeed;
 */
contract HelperConfig is Script {
    struct NetworkConfig {
        address priceFeed;
    }

    NetworkConfig public activeNetworkConfig;

    // Mock defaults for local testing
    uint8 private constant DECIMALS = 8;
    int256 private constant INITIAL_PRICE = 2000 * 10 ** 8;

    constructor() {
        // Populate canonical addresses where available. For local Anvil we leave
        // the priceFeed as address(0) so deploy scripts can explicitly deploy and
        // choose a mock (or pass an env override).
        if (block.chainid == 31337) {
            activeNetworkConfig = NetworkConfig({priceFeed: address(0)});
        } else if (block.chainid == 11155111) {
            // Sepolia
            activeNetworkConfig = NetworkConfig({priceFeed: 0x694AA1769357215DE4FAC081bf1f309aDC325306});
        } else if (block.chainid == 1) {
            // Mainnet
            activeNetworkConfig = NetworkConfig({priceFeed: 0x5f4eC3Df9cbd43714FE2740f5E3616155c5b8419});
        } else if (block.chainid == 5) {
            // Goerli
            activeNetworkConfig = NetworkConfig({priceFeed: 0xd4A33860578DE61dBaBdC8b23F586fcD1CCFa44E});
        } else {
            // Unknown network: default to zero and let scripts decide
            activeNetworkConfig = NetworkConfig({priceFeed: address(0)});
        }
    }

    /**
     * @notice Returns the effective NetworkConfig to use for deployment or tests.
     * @param envOverride Optional override address provided by a deploy script (vm.envOrAddress result).
     * If `envOverride` is non-zero, it is used. Otherwise the configured value is used.
     * If still zero on Anvil, this function will deploy and return a MockV3Aggregator.
     */
    function getConfig(address envOverride) public returns (NetworkConfig memory) {
        // Prefer explicit override
        if (envOverride != address(0)) {
            return NetworkConfig({priceFeed: envOverride});
        }

        // If the active config already contains an address, return it
        if (activeNetworkConfig.priceFeed != address(0)) {
            return activeNetworkConfig;
        }

        // On Anvil (local) deploy a mock and return it
        if (block.chainid == 31337) {
            return getAnvilEthUsdPriceFeed();
        }

        revert("HelperConfig: no price feed configured for this network");
    }

    function getAnvilEthUsdPriceFeed() internal returns (NetworkConfig memory) {
        MockV3Aggregator mock = new MockV3Aggregator(DECIMALS, INITIAL_PRICE);
        NetworkConfig memory anvilConfig = NetworkConfig({priceFeed: address(mock)});
        return anvilConfig;
    }

    function getSepoliaEthUsdPriceFeed() public pure returns (NetworkConfig memory) {
        return NetworkConfig({priceFeed: 0x694AA1769357215DE4FAC081bf1f309aDC325306});
    }
}