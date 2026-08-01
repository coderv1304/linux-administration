#!/usr/bin/env bash
set -euo pipefail

# backup.sh - Archives a target directory with timestamp, purges old backups
# Usage: ./backup.sh <source_dir> <backup_dir> [retention_days]

usage() {
  echo "Usage: $0 <source_dir> <backup_dir> [retention_days]"
  echo "  source_dir      Directory to back up"
  echo "  backup_dir      Where to store the backup archive"
  echo "  retention_days  Delete backups older than N days (default: 7)"
  exit 1
}

[[ $# -lt 2 ]] && usage
[[ "$1" == "--help" || "$1" == "-h" ]] && usage

SOURCE_DIR="$1"
BACKUP_DIR="$2"
RETENTION_DAYS="${3:-7}"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
LOG_FILE="/var/log/backup.log"

log() {
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

if [[ ! -d "$SOURCE_DIR" ]]; then
  log "ERROR: Source directory $SOURCE_DIR does not exist"
  exit 1
fi

mkdir -p "$BACKUP_DIR"
ARCHIVE_NAME="backup_${TIMESTAMP}.tar.gz"

log "Starting backup of $SOURCE_DIR"
tar -czf "${BACKUP_DIR}/${ARCHIVE_NAME}" -C "$(dirname "$SOURCE_DIR")" "$(basename "$SOURCE_DIR")"
log "Backup created: ${BACKUP_DIR}/${ARCHIVE_NAME} ($(du -h "${BACKUP_DIR}/${ARCHIVE_NAME}" | cut -f1))"

log "Purging backups older than ${RETENTION_DAYS} days"
find "$BACKUP_DIR" -name "backup_*.tar.gz" -mtime +"$RETENTION_DAYS" -exec rm -v {} \; | tee -a "$LOG_FILE"

log "Backup complete"
