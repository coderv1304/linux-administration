#!/usr/bin/env bash
#
# backup.sh - Encrypted, verified, self-testing backup script
#
# Features:
#   - Creates AES-256 encrypted backups (openssl enc, aes-256-cbc, pbkdf2)
#   - Verifies data integrity with SHA-256 checksums
#   - Tests automatic restore capability (decrypt + extract + verify in a temp dir)
#   - Cleans up backups older than a retention period
#   - Logs every step
#
# Usage:
#   ./backup.sh -s /path/to/source -d /path/to/backups -r 7
#
# Environment:
#   BACKUP_PASSPHRASE   Passphrase used for AES-256 encryption.
#                       If unset, the script prompts for one (not echoed).
#
set -euo pipefail

# ---------------------------------------------------------------------------
# Defaults
# ---------------------------------------------------------------------------
if [[ -f "$(dirname "$0")/../config/backup.conf" ]]; then
    source "$(dirname "$0")/../config/backup.conf"
else
    echo "WARNING: config/backup.conf not found, using defaults"
fi

# ---------------------------------------------------------------------------
# Logging helpers
# ---------------------------------------------------------------------------
log() {
    local level="$1"; shift
    local msg="$*"
    local line
    line="$(date '+%Y-%m-%d %H:%M:%S') [${level}] ${msg}"
    echo "${line}"
    # Fall back to /tmp if we don't have permission to write to LOG_DIR
    if mkdir -p "${LOG_DIR}" 2>/dev/null && [ -w "${LOG_DIR}" ]; then
        echo "${line}" >> "${LOG_FILE}"
    else
        echo "${line}" >> "/tmp/backup-sh.log"
    fi
}
log_info()  { log "INFO"  "$@"; }
log_error() { log "ERROR" "$@"; }

die() {
    log_error "$*"
    exit 1
}
# shellcheck disable=SC2329
cleanup_tmp() {
    if [[ -n "${RESTORE_TEST_DIR:-}" && -d "${RESTORE_TEST_DIR}" ]]; then
        rm -rf "${RESTORE_TEST_DIR}"
    fi
}
trap cleanup_tmp EXIT

usage() {
    cat <<EOF
Usage: $(basename "$0") -s SOURCE_DIR -d BACKUP_DIR [-r RETENTION_DAYS]

  -s SOURCE_DIR       Directory to back up (required)
  -d BACKUP_DIR       Directory to store backups in (required)
  -r RETENTION_DAYS   Delete backups older than this many days (default: ${RETENTION_DAYS})
  -h                  Show this help message

Environment:
  BACKUP_PASSPHRASE   Passphrase for AES-256 encryption. If not set, you will
                       be prompted interactively (input is hidden).
EOF
}

# ---------------------------------------------------------------------------
# Argument parsing
# ---------------------------------------------------------------------------
while getopts ":s:d:r:h" opt; do
    case "${opt}" in
        s) SOURCE_DIR="${OPTARG}" ;;
        d) BACKUP_DIR="${OPTARG}" ;;
        r) RETENTION_DAYS="${OPTARG}" ;;
        h) usage; exit 0 ;;
        \?) usage; die "Invalid option: -${OPTARG}" ;;
        :)  usage; die "Option -${OPTARG} requires an argument" ;;
    esac
done

[[ -z "${SOURCE_DIR}" || -z "${BACKUP_DIR}" ]] && { usage; die "SOURCE_DIR and BACKUP_DIR are required"; }
[[ -d "${SOURCE_DIR}" ]] || die "Source directory does not exist: ${SOURCE_DIR}"
[[ "${RETENTION_DAYS}" =~ ^[0-9]+$ ]] || die "Retention days must be a positive integer"

mkdir -p "${BACKUP_DIR}"

# ---------------------------------------------------------------------------
# Dependency check
# ---------------------------------------------------------------------------
for bin in tar openssl sha256sum; do
    command -v "${bin}" >/dev/null 2>&1 || die "Required binary not found: ${bin}"
done

# ---------------------------------------------------------------------------
# Passphrase handling
# ---------------------------------------------------------------------------
if [[ -z "${BACKUP_PASSPHRASE:-}" ]]; then
    read -r -s -p "Enter backup encryption passphrase: " BACKUP_PASSPHRASE
    echo
    [[ -n "${BACKUP_PASSPHRASE}" ]] || die "Passphrase cannot be empty"
fi

# ---------------------------------------------------------------------------
# Step 1: Create the archive and encrypt it (AES-256)
# ---------------------------------------------------------------------------
SOURCE_NAME="$(basename "${SOURCE_DIR}")"
ARCHIVE_NAME="${SOURCE_NAME}-${TIMESTAMP}.tar.gz"
ENC_NAME="${ARCHIVE_NAME}.enc"
ARCHIVE_PATH="${BACKUP_DIR}/${ARCHIVE_NAME}"
ENC_PATH="${BACKUP_DIR}/${ENC_NAME}"
CHECKSUM_PATH="${ENC_PATH}.sha256"

log_info "Starting backup of '${SOURCE_DIR}'"

tar -czf "${ARCHIVE_PATH}" -C "$(dirname "${SOURCE_DIR}")" "${SOURCE_NAME}" \
    || die "Failed to create archive"
log_info "Archive created: ${ARCHIVE_PATH}"

openssl enc -aes-256-cbc -pbkdf2 -iter 100000 -salt \
    -in "${ARCHIVE_PATH}" -out "${ENC_PATH}" -pass pass:"${BACKUP_PASSPHRASE}" \
    || { rm -f "${ARCHIVE_PATH}"; die "Encryption failed"; }
log_info "Archive encrypted (AES-256): ${ENC_PATH}"

# Plaintext archive is no longer needed once encrypted
rm -f "${ARCHIVE_PATH}"

# ---------------------------------------------------------------------------
# Step 2: Verify data integrity (SHA-256 checksum)
# ---------------------------------------------------------------------------
sha256sum "${ENC_PATH}" > "${CHECKSUM_PATH}"
log_info "SHA-256 checksum generated: ${CHECKSUM_PATH}"

if sha256sum -c "${CHECKSUM_PATH}" --status; then
    log_info "Checksum verification passed"
else
    die "Checksum verification FAILED for ${ENC_PATH}"
fi

# ---------------------------------------------------------------------------
# Step 3: Test automatic restore capability
# ---------------------------------------------------------------------------
RESTORE_TEST_DIR="$(mktemp -d /tmp/backup-restore-test.XXXXXX)"
log_info "Testing restore into temporary directory: ${RESTORE_TEST_DIR}"

DECRYPTED_PATH="${RESTORE_TEST_DIR}/${ARCHIVE_NAME}"

if openssl enc -d -aes-256-cbc -pbkdf2 -iter 100000 \
    -in "${ENC_PATH}" -out "${DECRYPTED_PATH}" -pass pass:"${BACKUP_PASSPHRASE}" 2>/dev/null; then
    log_info "Decryption test succeeded"
else
    die "Restore test FAILED: could not decrypt ${ENC_PATH}"
fi

if tar -tzf "${DECRYPTED_PATH}" >/dev/null 2>&1; then
    log_info "Archive integrity test succeeded (tar listing OK)"
else
    die "Restore test FAILED: decrypted archive is not a valid tar.gz"
fi

if tar -xzf "${DECRYPTED_PATH}" -C "${RESTORE_TEST_DIR}"; then
    RESTORED_FILE_COUNT="$(find "${RESTORE_TEST_DIR}/${SOURCE_NAME}" -type f | wc -l)"
    ORIGINAL_FILE_COUNT="$(find "${SOURCE_DIR}" -type f | wc -l)"
    if [[ "${RESTORED_FILE_COUNT}" -eq "${ORIGINAL_FILE_COUNT}" ]]; then
        log_info "Restore test PASSED: ${RESTORED_FILE_COUNT}/${ORIGINAL_FILE_COUNT} files match"
    else
        die "Restore test FAILED: file count mismatch (restored ${RESTORED_FILE_COUNT}, expected ${ORIGINAL_FILE_COUNT})"
    fi
else
    die "Restore test FAILED: could not extract archive"
fi

# ---------------------------------------------------------------------------
# Step 4: Clean up old backups automatically
# ---------------------------------------------------------------------------
log_info "Pruning backups older than ${RETENTION_DAYS} day(s) in ${BACKUP_DIR}"
DELETED_COUNT=0
while IFS= read -r -d '' old_file; do
    rm -f "${old_file}" "${old_file}.sha256"
    log_info "Deleted old backup: ${old_file}"
    DELETED_COUNT=$((DELETED_COUNT + 1))
done < <(find "${BACKUP_DIR}" -maxdepth 1 -name "*.tar.gz.enc" -mtime "+${RETENTION_DAYS}" -print0)

log_info "Pruning complete: ${DELETED_COUNT} old backup(s) removed"
log_info "Backup finished successfully: ${ENC_PATH}"

exit 0
