#!/usr/bin/env bash
#
# monitor.sh - System resource monitor with anomaly detection and trend tracking
#
# Features:
#   - Watches CPU, memory, disk usage
#   - Detects anomalies (deviation from recent rolling average, not just fixed thresholds)
#   - Alerts if hard thresholds are exceeded
#   - Tracks trends over time (appends readings to a CSV history file)
#
# Usage:
#   ./monitor.sh --cpu-threshold 75 --mem-threshold 80 --disk-threshold 85
#
set -euo pipefail

# ---------------------------------------------------------------------------
# Defaults
# ---------------------------------------------------------------------------
CPU_THRESHOLD=80
MEM_THRESHOLD=80
DISK_THRESHOLD=85
DISK_PATH="/"
HISTORY_SIZE=20          # how many past readings to keep for anomaly detection
ANOMALY_STDDEV_MULT=2    # flag as anomaly if reading is > N stddev from rolling mean

PREFERRED_LOG_DIR="/var/log/monitor-sh"
FALLBACK_LOG_DIR="/tmp/monitor-sh"

# Resolve one writable log directory up front and use it for both the log
# file and the history CSV, so they always agree on where data lives.
if mkdir -p "${PREFERRED_LOG_DIR}" 2>/dev/null && [ -w "${PREFERRED_LOG_DIR}" ]; then
    LOG_DIR="${PREFERRED_LOG_DIR}"
else
    mkdir -p "${FALLBACK_LOG_DIR}" 2>/dev/null || true
    LOG_DIR="${FALLBACK_LOG_DIR}"
fi
LOG_FILE="${LOG_DIR}/monitor.log"
HISTORY_FILE="${LOG_DIR}/history.csv"

# ---------------------------------------------------------------------------
# Logging
# ---------------------------------------------------------------------------
log() {
    local level="$1"; shift
    local line
    line="$(date '+%Y-%m-%d %H:%M:%S') [${level}] $*"
    echo "${line}"
    echo "${line}" >> "${LOG_FILE}" 2>/dev/null || true
}
log_info()  { log "INFO"  "$@"; }
log_warn()  { log "WARN"  "$@"; }
log_alert() { log "ALERT" "$@"; }

die() { log "ERROR" "$*"; exit 1; }

usage() {
    cat <<EOF
Usage: $(basename "$0") [--cpu-threshold N] [--mem-threshold N] [--disk-threshold N] [--disk-path PATH]

  --cpu-threshold N    Alert if CPU usage exceeds N percent (default: ${CPU_THRESHOLD})
  --mem-threshold N    Alert if memory usage exceeds N percent (default: ${MEM_THRESHOLD})
  --disk-threshold N   Alert if disk usage exceeds N percent (default: ${DISK_THRESHOLD})
  --disk-path PATH     Filesystem path to check disk usage for (default: ${DISK_PATH})
  -h, --help           Show this help message
EOF
}

# ---------------------------------------------------------------------------
# Argument parsing
# ---------------------------------------------------------------------------
while [[ $# -gt 0 ]]; do
    case "$1" in
        --cpu-threshold)  CPU_THRESHOLD="$2"; shift 2 ;;
        --mem-threshold)  MEM_THRESHOLD="$2"; shift 2 ;;
        --disk-threshold) DISK_THRESHOLD="$2"; shift 2 ;;
        --disk-path)      DISK_PATH="$2"; shift 2 ;;
        -h|--help)        usage; exit 0 ;;
        *) usage; die "Unknown argument: $1" ;;
    esac
done

# ---------------------------------------------------------------------------
# Metric collection
# ---------------------------------------------------------------------------

# CPU usage: sample /proc/stat twice, 1 second apart, compute % busy
get_cpu_usage() {
    local cpu_line1 cpu_line2
    read -r -a cpu_line1 < <(grep '^cpu ' /proc/stat)
    sleep 1
    read -r -a cpu_line2 < <(grep '^cpu ' /proc/stat)

    local i
    local -a prev=("${cpu_line1[@]:1}")
    local -a curr=("${cpu_line2[@]:1}")

    local prev_idle=$(( prev[3] + prev[4] ))
    local curr_idle=$(( curr[3] + curr[4] ))

    local prev_total=0 curr_total=0
    for i in "${!prev[@]}"; do prev_total=$(( prev_total + prev[i] )); done
    for i in "${!curr[@]}"; do curr_total=$(( curr_total + curr[i] )); done

    local total_delta=$(( curr_total - prev_total ))
    local idle_delta=$(( curr_idle - prev_idle ))

    if [[ "${total_delta}" -eq 0 ]]; then
        echo "0"
    else
        echo "scale=1; 100 * (${total_delta} - ${idle_delta}) / ${total_delta}" | bc
    fi
}

get_mem_usage() {
    free | awk '/^Mem:/ { printf "%.1f", ($2-$7)/$2 * 100 }'
}

get_disk_usage() {
    df -P "${DISK_PATH}" | awk 'NR==2 { gsub("%",""); print $5 }'
}

# ---------------------------------------------------------------------------
# Anomaly detection: compare current reading to rolling mean/stddev
# from HISTORY_FILE (per metric column)
# ---------------------------------------------------------------------------
check_anomaly() {
    local metric_name="$1"
    local current_value="$2"
    local column="$3"   # 2=cpu, 3=mem, 4=disk in history.csv

    [[ -f "${HISTORY_FILE}" ]] || return 0

    local recent
    recent="$(tail -n "${HISTORY_SIZE}" "${HISTORY_FILE}" | awk -F',' -v c="${column}" '{print $c}')"
    local count
    count="$(echo "${recent}" | grep -c '[0-9]' || true)"

    [[ "${count}" -lt 5 ]] && return 0   # not enough history yet

    local mean stddev
    read -r mean stddev < <(echo "${recent}" | awk '
        { sum+=$1; vals[NR]=$1; n++ }
        END {
            if (n==0) { print 0, 0; exit }
            m=sum/n
            for (i=1;i<=n;i++) { sq += (vals[i]-m)^2 }
            sd = sqrt(sq/n)
            printf "%.2f %.2f", m, sd
        }')

    # Avoid division/compare issues if stddev is ~0
    local deviation
    deviation="$(echo "${current_value} - ${mean}" | bc)"
    deviation="${deviation#-}"  # absolute value

    local threshold
    threshold="$(echo "${stddev} * ${ANOMALY_STDDEV_MULT}" | bc)"

    if (( $(echo "${stddev} > 0.5" | bc -l) )) && (( $(echo "${deviation} > ${threshold}" | bc -l) )); then
        log_warn "Anomaly detected in ${metric_name}: current=${current_value}% is ${deviation} points from rolling mean=${mean}% (stddev=${stddev})"
    fi
}

# ---------------------------------------------------------------------------
# Main collection loop (single pass; intended to be run periodically via systemd timer/cron)
# ---------------------------------------------------------------------------
CPU_USAGE="$(get_cpu_usage)"
MEM_USAGE="$(get_mem_usage)"
DISK_USAGE="$(get_disk_usage)"
TIMESTAMP_ISO="$(date '+%Y-%m-%d %H:%M:%S')"

log_info "CPU: ${CPU_USAGE}%  MEM: ${MEM_USAGE}%  DISK(${DISK_PATH}): ${DISK_USAGE}%"

# Threshold alerts
if (( $(echo "${CPU_USAGE} > ${CPU_THRESHOLD}" | bc -l) )); then
    log_alert "CPU usage ${CPU_USAGE}% exceeded threshold ${CPU_THRESHOLD}%"
fi
if (( $(echo "${MEM_USAGE} > ${MEM_THRESHOLD}" | bc -l) )); then
    log_alert "Memory usage ${MEM_USAGE}% exceeded threshold ${MEM_THRESHOLD}%"
fi
if (( DISK_USAGE > DISK_THRESHOLD )); then
    log_alert "Disk usage ${DISK_USAGE}% on ${DISK_PATH} exceeded threshold ${DISK_THRESHOLD}%"
fi

# Anomaly detection against rolling history
check_anomaly "CPU" "${CPU_USAGE}" 2
check_anomaly "Memory" "${MEM_USAGE}" 3
check_anomaly "Disk" "${DISK_USAGE}" 4

# Track trend: append this reading to history CSV
if [[ ! -f "${HISTORY_FILE}" ]]; then
    echo "timestamp,cpu_pct,mem_pct,disk_pct" > "${HISTORY_FILE}"
fi
echo "${TIMESTAMP_ISO},${CPU_USAGE},${MEM_USAGE},${DISK_USAGE}" >> "${HISTORY_FILE}"

exit 0
