# Gas and storage notes

## Storage layout

- `Schedule` packs `start`, `cliff`, and `duration` into one 256-bit slot when possible.
- `total`, `released`, and boolean flags occupy separate slots.
- `balanceOf`, `totalAllocated`, `totalReleased`, and `totalRevoked` are public counters.
- `_known` prevents duplicate schedules without scanning the beneficiary array.

## Write costs

- `createSchedule` writes one struct, one boolean, one array entry, and one counter.
- `release` writes `released`, `balanceOf`, and `totalReleased` when new units vest.
- `revoke` writes `total`, `revoked`, and `totalRevoked` once.
- Custom errors keep revert data small compared with string messages.

## Read costs

- `vested` and `claimable` are view functions with no storage writes.
- `vestedBatch` and `claimableBatch` loop over caller-supplied arrays; keep batches under 100 entries for RPC comfort.
- `scheduleOf` returns the full struct; use `vested` when only one value is needed.

## Bounds

- `duration` must be greater than zero.
- `cliff` must be between `start` and `start + duration`.
- `total` must be greater than zero.
- `release` reverts with `NothingToRelease` when no new units are vested.
