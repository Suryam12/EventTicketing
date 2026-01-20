// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/security/ReentrancyGuard.sol";

contract EventContract is ReentrancyGuard {

    struct Event {
        address payable organizer;
        string name;
        uint256 date;
        uint256 price;
        uint256 ticketCount;
        uint256 ticketRemain;
    }

    mapping(uint256 => Event) public events;
    mapping(address => mapping(uint256 => uint256)) public tickets;
    uint256 public nextId;

    event EventCreated(
        uint256 indexed id,
        address indexed organizer,
        string name,
        uint256 date,
        uint256 price,
        uint256 ticketCount
    );

    event TicketPurchased(uint256 indexed id, address indexed buyer, uint256 quantity);
    event TicketTransferred(uint256 indexed id, address indexed from, address indexed to, uint256 quantity);

    /* Create a new event */
    function createEvent(
        string memory name,
        uint256 date,
        uint256 price,
        uint256 ticketCount
    ) external {
        require(date > block.timestamp, "Event must be in the future");
        require(ticketCount > 0, "Ticket count must be greater than zero");

        events[nextId] = Event(
            payable(msg.sender),
            name,
            date,
            price,
            ticketCount,
            ticketCount
        );

        emit EventCreated(nextId, msg.sender, name, date, price, ticketCount);
        nextId++;
    }

    /* Buy tickets for an event */
    function buyTicket(
        uint256 id,
        uint256 quantity
    ) external payable nonReentrant {
        require(quantity > 0, "Quantity must be greater than zero");

        Event storage _event = events[id];
        require(_event.date != 0, "Event does not exist");
        require(_event.date > block.timestamp, "Event has already occurred");
        require(msg.value == _event.price * quantity, "Incorrect Ether amount");
        require(_event.ticketRemain >= quantity, "Not enough tickets available");

        _event.ticketRemain -= quantity;
        tickets[msg.sender][id] += quantity;

        (bool success, ) = _event.organizer.call{value: msg.value}("");
        require(success, "Payment failed");

        emit TicketPurchased(id, msg.sender, quantity);
    }

    /* Transfer tickets to another user */
    function transferTicket(
        uint256 id,
        uint256 quantity,
        address to
    ) external {
        require(quantity > 0, "Quantity must be greater than zero");

        Event storage _event = events[id];
        require(_event.date != 0, "Event does not exist");
        require(_event.date > block.timestamp, "Event has already occurred");
        require(tickets[msg.sender][id] >= quantity, "Not enough tickets");

        tickets[msg.sender][id] -= quantity;
        tickets[to][id] += quantity;

        emit TicketTransferred(id, msg.sender, to, quantity);
    }
}

//https://sepolia.etherscan.io/address/0xCD3E915e63a4Ab3B0AD6ae45B3A34F686f94225e#code