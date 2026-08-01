#!/usr/bin/env bash
set -euo pipefail

# user-management.sh - Add, remove, or list Linux users
# Usage: ./user-management.sh add <username>
#        ./user-management.sh remove <username>
#        ./user-management.sh list

usage() {
  echo "Usage: $0 {add|remove|list} [username]"
  exit 1
}

[[ $# -lt 1 ]] && usage

ACTION="$1"

case "$ACTION" in
  add)
    [[ $# -lt 2 ]] && { echo "Error: username required"; usage; }
    USERNAME="$2"
    if id "$USERNAME" >/dev/null 2>&1; then
      echo "Error: user '$USERNAME' already exists"
      exit 1
    fi
    sudo useradd -m -s /bin/bash "$USERNAME"
    echo "User '$USERNAME' created with home directory."
    ;;
  remove)
    [[ $# -lt 2 ]] && { echo "Error: username required"; usage; }
    USERNAME="$2"
    if ! id "$USERNAME" >/dev/null 2>&1; then
      echo "Error: user '$USERNAME' does not exist"
      exit 1
    fi
    read -rp "Remove user '$USERNAME' and their home directory? [y/N] " CONFIRM
    if [[ "$CONFIRM" =~ ^[Yy]$ ]]; then
      sudo userdel -r "$USERNAME"
      echo "User '$USERNAME' removed."
    else
      echo "Cancelled."
    fi
    ;;
  list)
    echo "Regular users (UID >= 1000):"
    awk -F: '$3 >= 1000 && $3 < 65534 {print "  " $1 " (UID: " $3 ")"}' /etc/passwd
    ;;
  *)
    usage
    ;;
esac
