// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {AggregatorV3Interface} from "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";
import {PriceConverter} from "./PriceConverter.sol";

error FundMe_NotOwner();

/**
 * @title FundMe
 * @notice A simple crowdfunding contract that uses Chainlink price feeds
 *         to enforce a minimum USD contribution.
 * @dev Keeps a list of funders and allows the owner to withdraw funds.
 */
contract FundMe {
    using PriceConverter for uint256;

    mapping(address => uint256) private s_addressToAmountFunded;
    address[] private s_funders;

    address private immutable I_OWNER;
    uint256 public constant MINIMUM_USD = 5 * 10 ** 18;

    AggregatorV3Interface private sPriceFeed;

    constructor(address priceFeed) {
        I_OWNER = msg.sender;
        sPriceFeed = AggregatorV3Interface(priceFeed);
    }

    /**
     * @notice Fund the contract. The amount must be >= MINIMUM_USD when converted.
     */
    function fund() public payable {
        require(msg.value.getConversionRate(sPriceFeed) >= MINIMUM_USD, "You need to spend more ETH!");
        if (s_addressToAmountFunded[msg.sender] == 0) {
            s_funders.push(msg.sender);
        }
        s_addressToAmountFunded[msg.sender] += msg.value;
    }

    /**
     * @notice Returns the version of the Chainlink price feed.
     */
    function getVersion() public view returns (uint256) {
        return sPriceFeed.version();
    }

    modifier onlyOwner() {
        if (msg.sender != I_OWNER) revert FundMe_NotOwner();
        _;
    }


    function cheaperWithdraw() public onlyOwner {
        address[] memory funders = s_funders;
        uint256 fundersLength = funders.length;

        
        for (uint256 i = 0; i < fundersLength; i++) {
            address funder = funders[i];
            s_addressToAmountFunded[funder] = 0;

        }
    

        (bool success, ) = payable(I_OWNER).call{value: address(this).balance}("");
        require(success, "Withdraw failed");
    }


    /**
     * @notice Withdraw all ETH to the owner and reset funders bookkeeping.
     */
    function withdraw() public onlyOwner {
        for (uint256 i = 0; i < s_funders.length; i++) {
            address funder = s_funders[i];
            s_addressToAmountFunded[funder] = 0;
        }
        delete s_funders;

        (bool success, ) = payable(I_OWNER).call{value: address(this).balance}("");
        require(success, "Withdraw failed");
    }

    fallback() external payable {
        fund();
    }

    receive() external payable {
        fund();
    }

    /* ========== Getters ========== */
    function getAddressToAmountFunded(address fundingAddress) external view returns (uint256) {
        return s_addressToAmountFunded[fundingAddress];
    }

    function getFunder(uint256 index) external view returns (address) {
        return s_funders[index];
    }

    function getOwner() external view returns (address) {
        return I_OWNER;
    }

    function getPriceFeed() external view returns (AggregatorV3Interface) {
        return sPriceFeed;
    }
}