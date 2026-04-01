// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

contract DrugLogistics {
    /* ================= ADMIN ================= */
    address public owner;

    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }

    constructor() {
        owner = msg.sender;
        roles[msg.sender] = Role.Manufacturer;  // ✅ FIXED: Auto-assigns Manufacturer role
    }

    /* ================= ROLES ================= */
    enum Role { None, Manufacturer, Distributor, Pharmacy, Verifier } // 0,1,2,3,4
    mapping(address => Role) public roles;

    // Gas: ~125k - Owner only role assignment
    function assignRole(address user, Role role) external onlyOwner {
        require(user != address(0), "Invalid address");
        roles[user] = role;
    }

    modifier onlyRole(Role r) {
        require(roles[msg.sender] == r, "Invalid role");
        _;
    }

    /* ================= STATUS ================= */
    enum Status { Manufactured, InTransit, Delivered, Sold } // 0,1,2,3

    /* ================= STRUCT ================= */
    struct Drug {
        string name;
        string batchId;
        string manufacturer;
        address currentOwner;
        Status status;
        uint256 timestamp;
        bool exists;
    }

    mapping(string => Drug) private drugs;

    /* ================= EVENTS ================= */
    event DrugRegistered(string batchId, string name, address manufacturer);
    event StatusUpdated(string batchId, Status status, address updater);
    event OwnershipTransferred(string batchId, address from, address to);

    /* ================= CORE FUNCTIONS ================= */

    // Gas: ~145k - Manufacturer only, creates new drug
    function registerDrug(
        string memory _batchId,
        string memory _name,
        string memory _manufacturer
    ) external onlyRole(Role.Manufacturer) { // Role 1
        require(bytes(_batchId).length > 0, "Invalid batchId");
        require(!drugs[_batchId].exists, "Drug already exists");

        Drug storage d = drugs[_batchId];
        d.name = _name;
        d.batchId = _batchId;
        d.manufacturer = _manufacturer;
        d.currentOwner = msg.sender;
        d.status = Status.Manufactured; // 0
        d.timestamp = block.timestamp;
        d.exists = true;

        emit DrugRegistered(_batchId, _name, msg.sender);
    }

    // Gas: ~85k - Current owner only
    function updateStatus(string memory _batchId, Status _status) external {
        Drug storage d = drugs[_batchId];
        require(d.exists, "Drug not found");
        require(msg.sender == d.currentOwner, "Not current owner");

        d.status = _status;
        d.timestamp = block.timestamp;
        emit StatusUpdated(_batchId, _status, msg.sender);  // ✅ ADDED
    }

    // Gas: ~95k - Current owner transfers to valid role
    function transferOwnership(string memory _batchId, address _newOwner) external {
        Drug storage d = drugs[_batchId];
        require(d.exists, "Drug not found");
        require(msg.sender == d.currentOwner, "Not current owner");
        require(_newOwner != address(0), "Invalid address");
        require(roles[_newOwner] != Role.None, "New owner has no role");

        address oldOwner = d.currentOwner;  // ✅ ADDED
        d.currentOwner = _newOwner;
        emit OwnershipTransferred(_batchId, oldOwner, _newOwner);  // ✅ ADDED
    }

    // Gas: ~22k - Public read only
    function getDrugDetails(string memory _batchId) external view returns (
        string memory name,
        string memory batchId,
        string memory manufacturer,
        address currentOwner,
        Status status,
        uint256 timestamp
    ) {
        Drug storage d = drugs[_batchId];
        require(d.exists, "Drug not found");
        return (d.name, d.batchId, d.manufacturer, d.currentOwner, d.status, d.timestamp);
    }

    // Gas: ~5k - Public verification
    function verifyDrug(string memory _batchId) external view returns (bool) {
        return drugs[_batchId].exists;
    }
}
