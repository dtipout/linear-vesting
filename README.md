# linear-vesting

Linear token vesting for one self-contained Solidity contract. A beneficiary receives a single schedule, vested units accrue from `start` after `cliff`, and `release()` credits the caller's balance.

## Quick start

```sh
solc --version
bash scripts/compile.sh
```

The compile helper calls `solc --bin --abi src/LinearVesting.sol` and prints bytecode plus ABI to stdout.

## Compiler flags

| Flag | Value | Purpose |
| --- | --- | --- |
| `--bin` | none | Emit deployment bytecode. |
| `--abi` | none | Emit the JSON ABI. |
| `--optimize` | none | Optional size reduction for production builds. |
| `--evm-version` | `paris` or newer | Match the target chain. |

## Contract calls

| Call | Inputs | Result |
| --- | --- | --- |
| `createSchedule` | beneficiary, total, start, cliff, duration, revocable | Creates one schedule. Owner only. |
| `vested` | account | Current vested units. |
| `claimable` | account | Vested units not yet released. |
| `release` | none | Credits newly vested units to `balanceOf`. |
| `revoke` | beneficiary | Removes unvested units from a revocable schedule. |
| `vestedBatch` | address array | Vested units for many accounts. |

## Sample session

```text
$ bash scripts/compile.sh
======= src/LinearVesting.sol:LinearTokenVesting =======
Binary:
608060405234801561001057600080fd5b50...
Contract JSON ABI:
[{"inputs":[],"stateMutability":"nonpayable","type":"constructor"}]
```

## Exit codes

| Code | Meaning |
| --- | --- |
| `0` | Compile completed. |
| `1` | `solc` reported a contract error. |
| `127` | `solc` is not installed or not on `PATH`. |

## Test command

```sh
solc --bin --abi src/LinearVesting.sol
```

Compilation is the test gate for this repository. Deployment notes live in `docs/DEPLOYMENT.md`; gas and storage notes live in `docs/GAS.md`.
