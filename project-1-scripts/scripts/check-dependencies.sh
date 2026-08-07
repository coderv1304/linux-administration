#!/usr/bin/env bash
#
# check-dependencies.sh - Verify that required binaries are installed
#
# Usage:
#   ./check-dependencies.sh git docker curl
#
set -euo pipefail

if [[ $# -eq 0 ]]; then
    echo "Usage: $(basename "$0") BINARY [BINARY ...]" >&2
    exit 1
fi

MISSING=()

for bin in "$@"; do
    if command -v "${bin}" >/dev/null 2>&1; then
        version_info="$(${bin} --version 2>/dev/null | head -n1 || echo "version unknown")"
        echo "[OK]      ${bin} -> $(command -v "${bin}")  (${version_info})"
    else
        echo "[MISSING] ${bin}"
        MISSING+=("${bin}")
    fi
done

echo
if [[ "${#MISSING[@]}" -eq 0 ]]; then
    echo "All ${#} dependencies satisfied."
    exit 0
else
    echo "${#MISSING[@]} dependency(ies) missing: ${MISSING[*]}"
    exit 1
fi
