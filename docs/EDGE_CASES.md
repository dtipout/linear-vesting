# Edge cases

## Before the cliff

- `vested` returns zero until the cliff timestamp.
- `release` reverts with `NothingToRelease`.
- `claimable` returns zero.

## At the end

- `vested` returns the full schedule total.
- `claimable` returns total minus released.
- A second `release` reverts after all units are claimed.

## Revocation

- Only revocable schedules can be revoked.
- Revocation keeps units vested at the revocation timestamp.
- Unvested units are added to `totalRevoked`.
- A revoked schedule cannot be revoked again.

## Input checks

- Zero beneficiary address reverts with `ZeroAddress`.
- Zero total or duration reverts with `InvalidSchedule`.
- Cliff before start or after end reverts with `InvalidCliff`.
- Duplicate beneficiary reverts with `ScheduleExists`.
