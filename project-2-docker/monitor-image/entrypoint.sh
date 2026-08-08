#!/bin/bash
set -euo pipefail

APP_HOME="/opt/monitor"
SCRIPT_DIR="${APP_HOME}/scripts"
CONFIG_DIR="${APP_HOME}/config"
LOG_DIR="/var/log/monitor"

log_info() {
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo "[$timestamp] [INFO] $1"
}

log_error() {
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo "[$timestamp] [ERROR] $1" >&2
}

init_environment() {
    log_info "Initializing Monitor Container"
    mkdir -p "$LOG_DIR"
    log_info "Environment ready"
}

setup_configuration() {
    log_info "Setting up configuration..."
    if [[ ! -f "$CONFIG_DIR/monitor.conf" ]]; then
        [[ -f "$CONFIG_DIR/monitor.conf.docker" ]] && \
            cp "$CONFIG_DIR/monitor.conf.docker" "$CONFIG_DIR/monitor.conf"
    fi
    
    [[ -n "${CPU_THRESHOLD:-}" ]] && \
        sed -i "s|^CPU_THRESHOLD=.*|CPU_THRESHOLD=${CPU_THRESHOLD}|" "$CONFIG_DIR/monitor.conf"
    [[ -n "${MEM_THRESHOLD:-}" ]] && \
        sed -i "s|^MEM_THRESHOLD=.*|MEM_THRESHOLD=${MEM_THRESHOLD}|" "$CONFIG_DIR/monitor.conf"
    [[ -n "${DISK_THRESHOLD:-}" ]] && \
        sed -i "s|^DISK_THRESHOLD=.*|DISK_THRESHOLD=${DISK_THRESHOLD}|" "$CONFIG_DIR/monitor.conf"
    
    log_info "Configuration ready"
}

check_dependencies() {
    log_info "Checking dependencies..."
    local required=("bash" "awk" "ps" "df")
    for cmd in "${required[@]}"; do
        if ! command -v "$cmd" &>/dev/null; then
            log_error "Missing: $cmd"
            return 1
        fi
    done
    log_info "Dependencies OK"
    return 0
}

run_monitor() {
    log_info "Starting monitoring service..."
    [[ ! -f "$SCRIPT_DIR/monitor.sh" ]] && {
        log_error "monitor.sh not found"
        return 1
    }
    [[ -f "$CONFIG_DIR/monitor.conf" ]] && source "$CONFIG_DIR/monitor.conf"
    log_info "Monitoring started - running continuously"
    exec "$SCRIPT_DIR/monitor.sh"
}

show_help() {
    cat <<'HELP'
Cipher-Watch Monitor Container v2.0.0

USAGE:
  docker run coderv1304/Cipher-Watch-monitor:latest [COMMAND]

COMMANDS:
  monitor  Start continuous monitoring
  shell    Interactive bash shell
  help     Show this help

EXAMPLES:
  docker run -e CPU_THRESHOLD=75 coderv1304/Cipher-Watch-monitor:latest
HELP
}

main() {
    local command="${1:-monitor}"
    init_environment
    setup_configuration
    check_dependencies || exit 1
    
    case "$command" in
        monitor) run_monitor ;;
        shell|bash) exec /bin/bash ;;
        help|--help|-h) show_help ;;
        *) log_error "Unknown: $command"; show_help; exit 1 ;;
    esac
}

main "$@"
