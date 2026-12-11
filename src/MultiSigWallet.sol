// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract MultiSigWallet {
    address[] public owners;
    mapping(address => bool) public isOwner;
    uint256 public requiredApprovals = 2;

    struct Transaction {
        address to;
        uint256 value;
        bool executed;
        uint256 approvalCount;
    }

    Transaction[] public transactions;
    mapping(uint256 => mapping(address => bool)) public approved;

    event Deposit(address indexed sender, uint256 amount);
    event Submit(uint256 indexed txId, address indexed to, uint256 value);
    event Approve(uint256 indexed txId, address indexed owner);
    event Execute(uint256 indexed txId);

    modifier onlyOwner() {
        require(isOwner[msg.sender], "not an owner");
        _;
    }

    constructor(address[] memory _owners) {
        require(_owners.length == 3, "need exactly 3 owners");
        for (uint256 i = 0; i < _owners.length; i++) {
            require(_owners[i] != address(0), "zero address owner");
            require(!isOwner[_owners[i]], "duplicate owner");
            isOwner[_owners[i]] = true;
            owners.push(_owners[i]);
        }
    }

    receive() external payable {
        emit Deposit(msg.sender, msg.value);
    }

    function submit(address to, uint256 value) public onlyOwner returns (uint256) {
        transactions.push(Transaction(to, value, false, 0));
        uint256 txId = transactions.length - 1;
        emit Submit(txId, to, value);
        return txId;
    }

    function approve(uint256 txId) public onlyOwner {
        Transaction storage txn = transactions[txId];
        require(!txn.executed, "already executed");
        require(!approved[txId][msg.sender], "already approved");
        approved[txId][msg.sender] = true;
        txn.approvalCount++;
        emit Approve(txId, msg.sender);
    }

    function execute(uint256 txId) public onlyOwner {
        Transaction storage txn = transactions[txId];
        require(!txn.executed, "already executed");
        require(txn.approvalCount >= requiredApprovals, "not enough approvals");
        txn.executed = true;
        (bool success,) = txn.to.call{value: txn.value}("");
        require(success, "payment failed");
        emit Execute(txId);
    }

    function getTransactionCount() public view returns (uint256) {
        return transactions.length;
    }
}
