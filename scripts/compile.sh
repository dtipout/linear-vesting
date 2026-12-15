#!/usr/bin/env bash
set -euo pipefail

if ! command -v solc >/dev/null 2>&1; then
  printf 'solc not found\n' >&2
  exit 127
fi

solc --bin --abi src/LinearVesting.sol
