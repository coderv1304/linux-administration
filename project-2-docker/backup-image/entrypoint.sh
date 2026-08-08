#!/bin/bash
set -euo pipefail

SCRIPT_DIR="${APP_HOME}/scripts"
CONFIG_DIR="${APP_HOME}/config"
LOG_DIR="/var/log/backup"
BACKUP_DEST="${BACKUP_DEST:-/backups}"

readonly SCRIPT_DIR CONFIG_DIR LOG_DIR BACKUP_DEST

_log_init() {
    mkdir -p "$LOG_DIR"
    exec > >(tee -a "$LOG_DIR/entrypoint.log")
    exec 2>&1
}

log_level() {
    local level="$1"
    local message="$2"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    printf "[%s] [%-5s] %s\n" "$timestamp" "$level" "$message"
}

log_info()  { log_level "INFO" "$1"; }
log_warn()  { log_level "WARN" "$1"; }
log_error() { log_level "ERROR" "$1"; }
log_debug() { 
    if [[ "${VERBOSE:-true}" == "true" ]]; then
        log_level "DEBUG" "$1"
    fi
}

init_environment() {
    log_info "═══════════════════════════════════════════════════════════════"
    log_info "Initializing Cipher-Watch Backup Container v2.0.0"
    log_info "═══════════════════════════════════════════════════════════════"
    log_info "User: $(whoami) (UID: $(id -u))"
    log_info "Hostname: $(hostname)"
    log_info ""
    
    local dirs=("$LOG_DIR" "$BACKUP_DEST" "/tmp/restore-test")
    for dir in "${dirs[@]}"; do
        [[ ! -d "$dir" ]] && mkdir -p "$dir"
    done
    
    log_info "Environment initialized ✓"
    log_info ""
}

check_dependencies() {
    log_info "Checking dependencies..."
    local required_cmds=("bash" "tar" "gzip" "openssl" "find" "sed" "awk")
    local missing=()
    
    for cmd in "${required_cmds[@]}"; do
        if command -v "$cmd" &>/dev/null; then
            log_debug "  ✓ $cmd"
        else
            log_error "  ✗ $cmd (MISSING)"
            missing+=("$cmd")
        fi
    done
    
    if [[ ${#missing[@]} -gt 0 ]]; then
        log_error "Missing dependencies: ${missing[*]}"
        return 2
    fi
    
    log_info "All dependencies available ✓"
    log_info ""
    return 0
}

setup_configuration() {
    log_info "Setting up configuration..."
    
    if [[ ! -f "$CONFIG_DIR/backup.conf" ]]; then
        if [[ -f "$CONFIG_DIR/backup.conf.docker" ]]; then
            cp "$CONFIG_DIR/backup.conf.docker" "$CONFIG_DIR/backup.conf"
            log_info "Using default configuration"
        else
            log_error "No configuration found!"
            return 1
        fi
    fi
    
    [[ -n "${ENCRYPTION_PASSWORD:-}" ]] && \
        sed -i "s|^ENCRYPTION_PASSWORD=.*|ENCRYPTION_PASSWORD=\"${ENCRYPTION_PASSWORD}\"|" \
        "$CONFIG_DIR/backup.conf"
    
    [[ -n "${BACKUP_SOURCE:-}" ]] && \
        sed -i "s|^BACKUP_SOURCE=.*|BACKUP_SOURCE=\"${BACKUP_SOURCE}\"|" \
        "$CONFIG_DIR/backup.conf"
    
    [[ -n "${RETENTION_DAYS:-}" ]] && \
        sed -i "s|^RETENTION_DAYS=.*|RETENTION_DAYS=${RETENTION_DAYS}|" \
        "$CONFIG_DIR/backup.conf"
    
    log_info "Configuration ready ✓"
    log_info ""
}

run_preflight_checks() {
    log_info "Running pre-flight checks..."
    local checks_passed=0
    local checks_total=0
    
    ((checks_total++))
    if [[ -w "$BACKUP_DEST" ]]; then
        log_debug "  ✓ Backup destination writable"
        ((checks_passed++))
    else
        log_error "  ✗ Backup destination not writable"
    fi
    
    ((checks_total++))
    if command -v openssl &>/dev/null; then
        log_debug "  ✓ Encryption available"
        ((checks_passed++))
    else
        log_error "  ✗ OpenSSL not available"
    fi
    
    log_info "Pre-flight: $checks_passed/$checks_total passed ✓"
    log_info ""
}

run_backup() {
    log_info "═══════════════════════════════════════════════════════════════"
    log_info "Running Backup Operation"
    log_info "═══════════════════════════════════════════════════════════════"
    
    if [[ ! -f "$SCRIPT_DIR/backup.sh" ]]; then
        log_error "backup.sh not found"
        return 3
    fi
    
    if [[ -f "$CONFIG_DIR/backup.conf" ]]; then
        source "$CONFIG_DIR/backup.conf"
    fi
    
    log_info "Backup configuration:"
    log_info "  Source: $BACKUP_SOURCE"
    log_info "  Destination: $BACKUP_DEST"
    log_info "  Retention: $RETENTION_DAYS days"
    log_info "  Encryption: ${ENCRYPTION_ENABLED:-false}"
    log_info ""
    
    if "$SCRIPT_DIR/backup.sh"; then
        log_info ""
        log_info "Backup completed successfully ✓"
        return 0
    else
        local exit_code=$?
        log_error "Backup failed with exit code $exit_code"
        return 3
    fi
}

run_monitor() {
    log_info "Starting Monitoring Service"
    if [[ ! -f "$SCRIPT_DIR/monitor.sh" ]]; then
        log_error "monitor.sh not found"
        return 3
    fi
    exec "$SCRIPT_DIR/monitor.sh"
}

run_shell() {
    log_info "Starting interactive shell..."
    exec /bin/bash
}

run_health_check() {
    log_info "Running health checks..."
    
    if [[ -w "$BACKUP_DEST" ]] && command -v openssl &>/dev/null; then
        log_info "✓ Health check passed"
        return 0
    else
        log_error "✗ Health check failed"
        return 1
    fi
}

show_help() {
    cat <<'HELP'
Cipher-Watch Backup Container v2.0.0

USAGE:
  docker run [OPTIONS] coderv1304/Cipher-Watch-backup:latest [COMMAND]

COMMANDS:
  backup   (default) Run backup once
  monitor  Start continuous monitoring
  shell    Interactive bash shell
  health   Run health checks
  help     Show this help

EXAMPLES:
  docker run -e ENCRYPTION_PASSWORD="secret" \
    -v /data:/data:ro -v backups:/backups \
    coderv1304/Cipher-Watch-backup:latest

ENVIRONMENT:
  ENCRYPTION_PASSWORD  (REQUIRED)
  BACKUP_SOURCE        (default: /home/backup/data)
  BACKUP_DEST          (default: /backups)
  RETENTION_DAYS       (default: 30)
HELP
}

main() {
    local command="${1:-backup}"
    
    _log_init
    init_environment
    
    if ! check_dependencies; then
        log_error "Dependency check failed"
        exit 2
    fi
    
    setup_configuration
    run_preflight_checks
    
    case "$command" in
        backup) run_backup; exit $? ;;
        monitor) run_monitor ;;
        shell|bash) run_shell ;;
        health) run_health_check; exit $? ;;
        help|--help|-h) show_help; exit 0 ;;
        *) log_error "Unknown command: $command"; show_help; exit 1 ;;
    esac
}

main "$@"
