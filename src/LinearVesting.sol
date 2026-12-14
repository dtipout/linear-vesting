// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title LinearTokenVesting
/// @notice Self-contained linear token vesting ledger.
/// @dev No external token calls are made. Released units are credited to balanceOf.
contract LinearTokenVesting {
    /// @notice Vesting schedule for one beneficiary.
    struct Schedule {
        uint64 start;
        uint64 cliff;
        uint64 duration;
        uint256 total;
        uint256 released;
        bool revocable;
        bool revoked;
    }

    /// @notice Contract administrator.
    address public owner;

    /// @notice Released but unspent units per beneficiary.
    mapping(address => uint256) public balanceOf;

    /// @notice Sum of all schedule totals ever created.
    uint256 public totalAllocated;

    /// @notice Sum of units released through release().
    uint256 public totalReleased;

    /// @notice Sum of units removed by revoke().
    uint256 public totalRevoked;

    mapping(address => Schedule) private _schedules;
    mapping(address => bool) private _known;
    address[] private _beneficiaries;

    /// @notice Emitted when ownership changes.
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    /// @notice Emitted when a schedule is created.
    event ScheduleCreated(address indexed beneficiary, uint256 total, uint64 start, uint64 cliff, uint64 duration, bool revocable);

    /// @notice Emitted when a beneficiary releases vested units.
    event Released(address indexed beneficiary, uint256 amount, uint256 timestamp);

    /// @notice Emitted when an owner revokes a revocable schedule.
    event Revoked(address indexed beneficiary, uint256 unvestedAmount);

    /// @notice Zero address was supplied.
    error ZeroAddress();

    /// @notice Schedule amount or duration is zero.
    error InvalidSchedule();

    /// @notice Cliff is before start or after the schedule end.
    error InvalidCliff();

    /// @notice Beneficiary already has a schedule.
    error ScheduleExists();

    /// @notice Beneficiary has no schedule.
    error NoSchedule();

    /// @notice Caller is not the contract owner.
    error Unauthorized();

    /// @notice Schedule is not revocable.
    error NotRevocable();

    /// @notice Schedule was already revoked.
    error AlreadyRevoked();

    /// @notice No newly vested units are available.
    error NothingToRelease();

    /// @notice Restricts a function to the contract owner.
    modifier onlyOwner() {
        if (msg.sender != owner) revert Unauthorized();
        _;
    }

    /// @notice Sets the deployer as the initial owner.
    constructor() {
        owner = msg.sender;
        emit OwnershipTransferred(address(0), msg.sender);
    }

    /// @notice Creates one linear schedule for a beneficiary.
    /// @param beneficiary Address that can release vested units.
    /// @param total Total units in the schedule.
    /// @param start Unix timestamp when vesting begins.
    /// @param cliff Unix timestamp before which nothing is vested.
    /// @param duration Vesting length in seconds after start.
    /// @param revocable Whether the owner can revoke unvested units.
    function createSchedule(
        address beneficiary,
        uint256 total,
        uint64 start,
        uint64 cliff,
        uint64 duration,
        bool revocable
    ) external onlyOwner {
        if (beneficiary == address(0)) revert ZeroAddress();
        if (total == 0 || duration == 0) revert InvalidSchedule();
        if (cliff < start || uint256(cliff) > uint256(start) + uint256(duration)) revert InvalidCliff();
        if (_known[beneficiary]) revert ScheduleExists();

        _schedules[beneficiary] = Schedule({
            start: start,
            cliff: cliff,
            duration: duration,
            total: total,
            released: 0,
            revocable: revocable,
            revoked: false
        });
        _known[beneficiary] = true;
        _beneficiaries.push(beneficiary);
        totalAllocated += total;

        emit ScheduleCreated(beneficiary, total, start, cliff, duration, revocable);
    }

    /// @notice Returns the vested amount for an account at the current timestamp.
    /// @param account Beneficiary address.
    /// @return Vested units, capped at the schedule total.
    function vested(address account) public view returns (uint256) {
        return vestedAt(account, block.timestamp);
    }

    /// @notice Returns the vested amount for an account at a specific timestamp.
    /// @param account Beneficiary address.
    /// @param timestamp Unix timestamp to evaluate.
    /// @return Vested units, capped at the schedule total.
    function vestedAt(address account, uint256 timestamp) public view returns (uint256) {
        Schedule storage schedule = _schedules[account];
        if (schedule.total == 0) return 0;
        if (schedule.revoked) return schedule.total;
        if (timestamp < uint256(schedule.start) || timestamp < uint256(schedule.cliff)) return 0;

        uint256 end = uint256(schedule.start) + uint256(schedule.duration);
        if (timestamp >= end) return schedule.total;

        uint256 elapsed = timestamp - uint256(schedule.start);
        return (schedule.total * elapsed) / uint256(schedule.duration);
    }

    /// @notice Returns units vested but not yet released.
    /// @param account Beneficiary address.
    /// @return Claimable units.
    function claimable(address account) public view returns (uint256) {
        Schedule storage schedule = _schedules[account];
        uint256 vestedNow = vested(account);
        if (vestedNow <= schedule.released) return 0;
        return vestedNow - schedule.released;
    }

    /// @notice Releases all newly vested units to the caller's balance.
    /// @return amount Units credited by this call.
    function release() external returns (uint256 amount) {
        if (!_known[msg.sender]) revert NoSchedule();
        Schedule storage schedule = _schedules[msg.sender];

        uint256 vestedNow = vested(msg.sender);
        if (vestedNow <= schedule.released) revert NothingToRelease();

        amount = vestedNow - schedule.released;
        schedule.released = vestedNow;
        balanceOf[msg.sender] += amount;
        totalReleased += amount;

        emit Released(msg.sender, amount, block.timestamp);
    }

    /// @notice Revokes unvested units from a revocable schedule.
    /// @param beneficiary Beneficiary address.
    function revoke(address beneficiary) external onlyOwner {
        if (!_known[beneficiary]) revert NoSchedule();
        Schedule storage schedule = _schedules[beneficiary];
        if (!schedule.revocable) revert NotRevocable();
        if (schedule.revoked) revert AlreadyRevoked();

        uint256 vestedNow = vested(beneficiary);
        uint256 unvested = schedule.total > vestedNow ? schedule.total - vestedNow : 0;
        schedule.total = vestedNow;
        schedule.revoked = true;
        totalRevoked += unvested;

        emit Revoked(beneficiary, unvested);
    }

    /// @notice Transfers contract ownership.
    /// @param newOwner New administrator address.
    function transferOwnership(address newOwner) external onlyOwner {
        if (newOwner == address(0)) revert ZeroAddress();
        address previous = owner;
        owner = newOwner;
        emit OwnershipTransferred(previous, newOwner);
    }

    /// @notice Returns a beneficiary schedule.
    /// @param beneficiary Beneficiary address.
    /// @return schedule Stored schedule values.
    function scheduleOf(address beneficiary) external view returns (Schedule memory schedule) {
        return _schedules[beneficiary];
    }

    /// @notice Number of schedules created.
    /// @return count Beneficiary count.
    function beneficiaryCount() external view returns (uint256 count) {
        return _beneficiaries.length;
    }

    /// @notice Beneficiary address at an index.
    /// @param index Zero-based index.
    /// @return beneficiary Address at the index.
    function beneficiaryAt(uint256 index) external view returns (address beneficiary) {
        return _beneficiaries[index];
    }

    /// @notice Batch view for vested amounts.
    /// @param accounts Beneficiary addresses.
    /// @return amounts Vested units for each address.
    function vestedBatch(address[] calldata accounts) external view returns (uint256[] memory amounts) {
        amounts = new uint256[](accounts.length);
        for (uint256 i = 0; i < accounts.length; i++) {
            amounts[i] = vested(accounts[i]);
        }
    }

    /// @notice Batch view for claimable amounts.
    /// @param accounts Beneficiary addresses.
    /// @return amounts Claimable units for each address.
    function claimableBatch(address[] calldata accounts) external view returns (uint256[] memory amounts) {
        amounts = new uint256[](accounts.length);
        for (uint256 i = 0; i < accounts.length; i++) {
            amounts[i] = claimable(accounts[i]);
        }
    }
}
