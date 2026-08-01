#!/usr/bin/env bash
set -euo pipefail

# logs-rotation.sh - Rotates a log file once it exceeds a size threshold
# Usage: ./logs-rotation.sh <log_file> [max_size_kb] [keep_count]

usage() {
  echo "Usage: $0 <log_file> [max_size_kb] [keep_count]"
  echo "  max_size_kb  Rotate if file exceeds this size in KB (default: 1024)"
  echo "  keep_count   Number of rotated copies to keep (default: 5)"
  exit 1
}

[[ $# -lt 1 ]] && usage
[[ "$1" == "--help" || "$1" == "-h" ]] && usage

LOG_FILE="$1"
MAX_SIZE_KB="${2:-1024}"
KEEP_COUNT="${3:-5}"

if [[ ! -f "$LOG_FILE" ]]; then
  echo "Error: $LOG_FILE does not exist"
  exit 1
fi

if [[ ! -w "$LOG_FILE" ]]; then
  echo "Error: no write permission on $LOG_FILE (try running with sudo, or check file ownership)"
  exit 1
fi

if [[ ! -w "$(dirname "$LOG_FILE")" ]]; then
  echo "Error: no write permission on directory $(dirname "$LOG_FILE")"
  exit 1
fi

FILE_SIZE_KB=$(du -k "$LOG_FILE" | cut -f1)

if (( FILE_SIZE_KB < MAX_SIZE_KB )); then
  echo "No rotation needed: ${LOG_FILE} is ${FILE_SIZE_KB}KB (threshold: ${MAX_SIZE_KB}KB)"
  exit 0
fi

echo "Rotating ${LOG_FILE} (${FILE_SIZE_KB}KB exceeds ${MAX_SIZE_KB}KB)"

# Shift existing rotated logs: .4 -> .5, .3 -> .4, etc.
# Use -f to force overwrite, and check permission on each file before attempting the move
for ((i=KEEP_COUNT-1; i>=1; i--)); do
  OLD="${LOG_FILE}.${i}.gz"
  NEW="${LOG_FILE}.$((i+1)).gz"
  if [[ -f "$OLD" ]]; then
    if [[ ! -w "$OLD" ]]; then
      echo "Warning: no write permission on ${OLD}, skipping shift (check ownership with 'ls -l ${OLD}')"
      continue
    fi
    mv -f "$OLD" "$NEW" 2>/dev/null || {
      echo "Warning: failed to move ${OLD} to ${NEW}, removing stale ${OLD} instead"
      rm -f "$OLD" 2>/dev/null || echo "Warning: could not remove ${OLD} either - check ownership"
    }
  fi
done

gzip -c "$LOG_FILE" > "${LOG_FILE}.1.gz"
: > "$LOG_FILE"   # truncate original, don't delete (preserves file handles)

# Delete anything beyond keep_count
find "$(dirname "$LOG_FILE")" -maxdepth 1 -name "$(basename "$LOG_FILE").*.gz" 2>/dev/null | \
  sort -t. -k2 -n | head -n -"$KEEP_COUNT" | xargs -r rm -f

echo "Rotation complete. Kept last ${KEEP_COUNT} archives."
