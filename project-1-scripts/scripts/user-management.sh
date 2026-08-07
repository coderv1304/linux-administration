#!/usr/bin/env bash
#
# user-management.sh - Add / remove / list Linux users, with an audit log
#
# Usage:
#   sudo ./user-management.sh add newuser
#   sudo ./user-management.sh remove newuser
#   ./user-management.sh list
#
set -euo pipefail

AUDIT_LOG_DIR="/var/log/user-management-sh"
AUDIT_LOG="${AUDIT_LOG_DIR}/audit.log"

audit() {
    local action="$1" target="$2" result="$3"
    local line
    line="$(date '+%Y-%m-%d %H:%M:%S') | executor=$(whoami) | action=${action} | user=${target} | result=${result}"
    if mkdir -p "${AUDIT_LOG_DIR}" 2>/dev/null && [ -w "${AUDIT_LOG_DIR}" ]; then
        echo "${line}" >> "${AUDIT_LOG}"
    else
        echo "${line}" >> "/tmp/user-management-audit.log"
    fi
}

usage() {
    cat <<EOF
Usage: $(basename "$0") COMMAND [USERNAME]

Commands:
  add USERNAME      Create a new user (requires root)
  remove USERNAME   Remove a user and their home directory (requires root)
  list              List all regular (non-system) users
EOF
}

require_root() {
    if [[ "${EUID}" -ne 0 ]]; then
        echo "Error: '$1' requires root privileges. Try: sudo $0 $*" >&2
        exit 1
    fi
}

cmd_add() {
    local username="$1"
    require_root "add"

    if id "${username}" >/dev/null 2>&1; then
        echo "User '${username}' already exists." >&2
        audit "add" "${username}" "failed:already_exists"
        exit 1
    fi

    if useradd -m -s /bin/bash "${username}"; then
        echo "User '${username}' created."
        echo "Set a password with: passwd ${username}"
        audit "add" "${username}" "success"
    else
        audit "add" "${username}" "failed"
        exit 1
    fi
}

cmd_remove() {
    local username="$1"
    require_root "remove"

    if ! id "${username}" >/dev/null 2>&1; then
        echo "User '${username}' does not exist." >&2
        audit "remove" "${username}" "failed:not_found"
        exit 1
    fi

    if userdel -r "${username}" 2>/dev/null; then
        echo "User '${username}' removed (including home directory)."
        audit "remove" "${username}" "success"
    else
        audit "remove" "${username}" "failed"
        exit 1
    fi
}

cmd_list() {
    echo "UID range 1000-59999 (regular, non-system users):"
    awk -F: '($3>=1000 && $3<60000) { printf "  %-20s uid=%s home=%s shell=%s\n", $1, $3, $6, $7 }' /etc/passwd
}

[[ $# -lt 1 ]] && { usage; exit 1; }

case "$1" in
    add)
        [[ $# -eq 2 ]] || { usage; exit 1; }
        cmd_add "$2"
        ;;
    remove)
        [[ $# -eq 2 ]] || { usage; exit 1; }
        cmd_remove "$2"
        ;;
    list)
        cmd_list
        ;;
    -h|--help)
        usage
        ;;
    *)
        usage
        exit 1
        ;;
esac
