#!/usr/bin/env bash
#
# logs-rotation.sh - Rotate a log file once it exceeds a size threshold, archive it
#
# Usage:
#   ./logs-rotation.sh /var/log/app.log 1024 5
#   (rotate /var/log/app.log if it exceeds 1024 KB, keep 5 archived copies)
#
set -euo pipefail

LOG_FILE="${1:-}"
SIZE_THRESHOLD_KB="${2:-1024}"
KEEP_ARCHIVES="${3:-5}"

usage() {
    echo "Usage: $(basename "$0") LOG_FILE [SIZE_THRESHOLD_KB=1024] [KEEP_ARCHIVES=5]" >&2
}

if [[ -z "${LOG_FILE}" ]]; then
    usage
    exit 1
fi

if [[ ! -f "${LOG_FILE}" ]]; then
    echo "Log file not found: ${LOG_FILE}" >&2
    exit 1
fi

SIZE_KB="$(du -k "${LOG_FILE}" | cut -f1)"

if [[ "${SIZE_KB}" -lt "${SIZE_THRESHOLD_KB}" ]]; then
    echo "$(date '+%Y-%m-%d %H:%M:%S') ${LOG_FILE} is ${SIZE_KB}KB, below threshold ${SIZE_THRESHOLD_KB}KB. No rotation needed."
    exit 0
fi

TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
ARCHIVE_PATH="${LOG_FILE}.${TIMESTAMP}.gz"

# Rotate: copy+truncate so anything still writing to the open file descriptor
# keeps working (standard log-rotation technique).
cp "${LOG_FILE}" "${LOG_FILE}.tmp"
: > "${LOG_FILE}"
gzip -c "${LOG_FILE}.tmp" > "${ARCHIVE_PATH}"
rm -f "${LOG_FILE}.tmp"

echo "$(date '+%Y-%m-%d %H:%M:%S') Rotated ${LOG_FILE} (${SIZE_KB}KB) -> ${ARCHIVE_PATH}"

# Clean up old archives beyond the retention count
ARCHIVE_DIR="$(dirname "${LOG_FILE}")"
BASE_NAME="$(basename "${LOG_FILE}")"

mapfile -t ARCHIVES < <(find "${ARCHIVE_DIR}" -maxdepth 1 -name "${BASE_NAME}.*.gz" | sort -r)

if [[ "${#ARCHIVES[@]}" -gt "${KEEP_ARCHIVES}" ]]; then
    for ((i = KEEP_ARCHIVES; i < ${#ARCHIVES[@]}; i++)); do
        rm -f "${ARCHIVES[$i]}"
        echo "$(date '+%Y-%m-%d %H:%M:%S') Removed old archive: ${ARCHIVES[$i]}"
    done
fi

exit 0
