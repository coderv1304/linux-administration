
#!/bin/bash
set -euo pipefail

BACKUP_DEST="/backups"
LOG_FILE="/var/log/backup/backup.log"

if [[ ! -w "$BACKUP_DEST" ]]; then
    echo "ERROR: Backup destination not writable"
    exit 1
fi

if [[ $(($(date +%s) - $(stat -c%Y "$LOG_FILE" 2>/dev/null || echo 0))) -gt 172800 ]]; then
    echo "WARNING: No backup activity in 48 hours"
fi

if ! command -v openssl &>/dev/null; then
    echo "ERROR: OpenSSL not available"
    exit 1
fi

echo "✓ Health check passed"
exit 0
