// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/utils/Counters.sol";

/// @title NFT Marketplace
/// @notice Decentralized NFT marketplace with royalty distribution
contract NFTMarketplace is ReentrancyGuard {
    using Counters for Counters.Counter;
    Counters.Counter private _itemIds;
    IERC20 public paymentToken;

    struct Listing {
        uint256 itemId;
        address nftContract;
        uint256 tokenId;
        address seller;
        uint256 price;
        bool active;
    }

    mapping(uint256 => Listing) public listings;
    uint256 public platformFee = 250;
    address public feeRecipient;

    event Listed(uint256 indexed itemId, address indexed nftContract, uint256 indexed tokenId, address seller, uint256 price);
    event Sold(uint256 indexed itemId, address buyer, uint256 price);
    event Delisted(uint256 indexed itemId);

    constructor(address _paymentToken) {
        paymentToken = IERC20(_paymentToken);
        feeRecipient = msg.sender;
    }

    function listItem(address nftContract, uint256 tokenId, uint256 price) external nonReentrant {
        require(price > 0, "Price must be > 0");
        IERC721(nftContract).transferFrom(msg.sender, address(this), tokenId);
        _itemIds.increment();
        uint256 itemId = _itemIds.current();
        listings[itemId] = Listing(itemId, nftContract, tokenId, msg.sender, price, true);
        emit Listed(itemId, nftContract, tokenId, msg.sender, price);
    }

    function buyItem(uint256 itemId) external nonReentrant {
        Listing storage item = listings[itemId];
        require(item.active, "Not active");
        require(item.price > 0, "Invalid price");
        item.active = false;
        uint256 fee = (item.price * platformFee) / 10000;
        uint256 sellerProceeds = item.price - fee;
        paymentToken.transferFrom(msg.sender, feeRecipient, fee);
        paymentToken.transferFrom(msg.sender, item.seller, sellerProceeds);
        IERC721(item.nftContract).transferFrom(address(this), msg.sender, item.tokenId);
        emit Sold(itemId, msg.sender, item.price);
    }

    function cancelListing(uint256 itemId) external nonReentrant {
        Listing storage item = listings[itemId];
        require(item.active, "Not active");
        require(item.seller == msg.sender, "Not seller");
        item.active = false;
        IERC721(item.nftContract).transferFrom(address(this), msg.sender, item.tokenId);
        emit Delisted(itemId);
    }

    function getActiveListings() external view returns (Listing[] memory) {
        uint256 total = _itemIds.current();
        uint256 activeCount = 0;
        for (uint256 i = 1; i <= total; i++) {
            if (listings[i].active) activeCount++;
        }
        Listing[] memory active = new Listing[](activeCount);
        uint256 index = 0;
        for (uint256 i = 1; i <= total; i++) {
            if (listings[i].active) { active[index] = listings[i]; index++; }
        }
        return active;
    }
}
