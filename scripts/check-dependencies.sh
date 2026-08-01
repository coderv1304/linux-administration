#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "Usage: $0 <binary1> <binary2> ..."
  echo "Example: $0 git docker curl"
  exit 1
}

[[ $# -eq 0 ]] && usage
[[ "$1" == "--help" || "$1" == "-h" ]] && usage

MISSING=()

for bin in "$@"; do
  if command -v "$bin" >/dev/null 2>&1; then
    echo "[OK]      $bin -> $(command -v "$bin")"
  else
    echo "[MISSING] $bin"
    MISSING+=("$bin")
  fi
done

if [[ ${#MISSING[@]} -gt 0 ]]; then
  echo ""
  echo "Missing dependencies: ${MISSING[*]}"
  exit 1
else
  echo ""
  echo "All dependencies satisfied."
  exit 0
fi
