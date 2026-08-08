
#!/bin/bash
set -euo pipefail

LOG_DIR="/var/log/monitor"

[[ -d "$LOG_DIR" ]] || { echo "ERROR: Log dir missing"; exit 1; }
command -v ps &>/dev/null && command -v df &>/dev/null || { echo "ERROR: Tools missing"; exit 1; }

echo "✓ Health check passed"
exit 0
