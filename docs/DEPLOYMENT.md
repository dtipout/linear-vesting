# Deployment checklist

## Preflight

1. Install `solc` 0.8.20 or newer and confirm `solc --version`.
2. Compile with `solc --bin --abi src/LinearVesting.sol`.
3. Confirm the ABI contains `createSchedule`, `vested`, `release`, and `revoke`.
4. Review the owner address; the deployer becomes owner in the constructor.

## Deploy

1. Deploy `LinearTokenVesting` with no constructor arguments.
2. Record the deployed address and the deployment block.
3. Verify the source with the exact compiler version and optimization settings.

## Create schedules

1. Choose a start timestamp in the future.
2. Set the cliff at or after start and no later than start plus duration.
3. Set duration in seconds; a 365-day schedule uses `31536000`.
4. Mark only founder or advisor schedules as revocable.

## Post-deploy checks

- `owner()` returns the expected administrator.
- `beneficiaryCount()` starts at zero.
- `vested(address)` returns zero before the cliff.
- `claimable(address)` returns zero before release.
- A revoked schedule cannot be revoked twice.

## Operations

- Use `vestedBatch` and `claimableBatch` for read-only dashboards.
- Use `revoke` only after confirming the schedule is revocable.
- Transfer ownership with `transferOwnership`; zero address is rejected.
