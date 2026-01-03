// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {Test} from "forge-std/Test.sol";
import {console} from "forge-std/console.sol";

import {FundMe} from "../../src/FundMe.sol";
import {MockV3Aggregator} from "chainlink-brownie-contracts/contracts/src/v0.8/tests/MockV3Aggregator.sol";

contract FundMeTest is Test {
    FundMe public fundMe;
    MockV3Aggregator public mockPriceFeed;

    address  USER = makeAddr("user");
    uint256 constant SEND_VALUE = 0.5 ether;
    uint256 constant STARTING_BALANCE = 10 ether;



    function setUp() external {
        // deploy a mock price feed with 8 decimals and an initial price of 2000 USD
        mockPriceFeed = new MockV3Aggregator(8, 2000 * 10 ** 8);
        // deploy FundMe with the mock price feed; this test contract becomes the owner
        fundMe = new FundMe(address(mockPriceFeed));
        vm.deal(USER, 10 ether);    
    }

    function testMinimiumDollarisFive() public view {
        assertEq(fundMe.MINIMUM_USD(), 5e18);
    }

    function testOwnerIsMsgSender() public view {
        console.log("Test contract address:", address(this));
        console.log("FundMe owner:", fundMe.getOwner());
        assertEq(fundMe.getOwner(), address(this));
    }

    function testFundFailsWithoutEnoughEth() public {
        vm.expectRevert();
        fundMe.fund();
    }

    function testPriceFeedVersionIsAccurate() public view {
        uint256 version = fundMe.getVersion();
        assertEq(version, mockPriceFeed.version());
    }

    function testFundUpdatesFundedDataStructure() public {
        // fund with 0.5 ether from USER
        vm.prank(USER); // then the next tx will be from USER
        fundMe.fund{value: SEND_VALUE}();
        uint256 amountFunded = fundMe.getAddressToAmountFunded(USER);
        assertEq(amountFunded, SEND_VALUE);
    }

    function testFundPassWithEnoughEth() public {
        fundMe.fund{value: STARTING_BALANCE}();
        uint256 amountFunded = fundMe.getAddressToAmountFunded(address(this));
        assertEq(amountFunded, STARTING_BALANCE);
    }


  function testAddsFunderToArrayOffFunders() public {
      vm.prank(USER);
      fundMe.fund{value: SEND_VALUE}();
      address funder = fundMe.getFunder(0);
      assertEq(funder, USER);

  }


     modifier funded() {
     vm.prank(USER);
     fundMe.fund{value: SEND_VALUE}();
     _;


}


   function testOnlyOwnerCanWithdraw() public funded {
      vm.prank(USER);
      vm.expectRevert();
      fundMe.withdraw();
  }


    function testWithdrawWithASingleFunder() public {
        // Arrange
        // Make sure the contract has funds: USER funds the contract
        vm.prank(USER);
        fundMe.fund{value: SEND_VALUE}();

        uint256 startingFundMeBalance = address(fundMe).balance;
        uint256 startingOwnerBalance = address(this).balance;
    


        // Act
        vm.prank(fundMe.getOwner());
        fundMe.withdraw();

        // Assert
        uint256 endingFundMeBalance = address(fundMe).balance;
        uint256 endingOwnerBalance = address(this).balance;
        assertEq(endingFundMeBalance, 0);
        assertEq(
            startingFundMeBalance + startingOwnerBalance,
            endingOwnerBalance
        );
    }

    // Allow the test contract to receive ETH when FundMe withdraws
    receive() external payable {}

  function testWithdrawFromMultipleFunders() public {
      // Arrange
      uint160 numberOfFunders = 10;
      uint160 startingFunderIndex ;
     

      for (uint160 i = startingFunderIndex; i <= numberOfFunders; i++) {
          // vm.prank changes the msg.sender for the next tx
          hoax(address(i), SEND_VALUE); // hoax = vm.prank + vm.deal
          fundMe.fund{value: SEND_VALUE}();
      }




        uint256 startingOwnerBalance = address(fundMe.getOwner()).balance;
        uint256 startingFundMeBalance = address(fundMe).balance;

      // Act
    
      vm.startPrank(fundMe.getOwner());
      fundMe.withdraw();
       vm.stopPrank();






      // Assert
      assertEq(address(fundMe).balance, 0);
      assertEq(
          startingFundMeBalance + startingOwnerBalance,
          address(fundMe.getOwner()).balance
      );    

  }

function testWithdrawFromMultipleFundersCheaper() public {
      // Arrange
      uint160 numberOfFunders = 10;
      uint160 startingFunderIndex ;
     

      for (uint160 i = startingFunderIndex; i <= numberOfFunders; i++) {
          // vm.prank changes the msg.sender for the next tx
          hoax(address(i), SEND_VALUE); // hoax = vm.prank + vm.deal
          fundMe.fund{value: SEND_VALUE}();
      }




        uint256 startingOwnerBalance = address(fundMe.getOwner()).balance;
        uint256 startingFundMeBalance = address(fundMe).balance;

      // Act
    
      vm.startPrank(fundMe.getOwner());
      fundMe.cheaperWithdraw();
       vm.stopPrank();






      // Assert
      assertEq(address(fundMe).balance, 0);
      assertEq(
          startingFundMeBalance + startingOwnerBalance,
          address(fundMe.getOwner()).balance
      );    

  }



}