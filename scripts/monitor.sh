#!/usr/bin/env bash
set -euo pipefail

CPU_THRESHOLD=80
MEM_THRESHOLD=80
DISK_THRESHOLD=85
LOG_FILE="/var/log/monitor.log"

usage() {
	echo "usage: $0 [--cpu-threshold N] [--mem-threshold N] [--disk-threshold N]"
       echo " Defaults: CPU=${CPU_THRESHOLD}%, MEM=${MEM_THRESHOLD}%, DISK=${DISK_THRESHOLD}%"

exit 0
}

while [[ $# -gt 0 ]]; do
  case "$1" in
	  --help|-h) usage ;;
	  --cpu-threshold) CPU_THRESHOLD="$2"; shift 2 ;;
	  --mem-threshold) MEM_THRESHOLD="$2"; shift 2 ;;
	  --disk-threshold) DISK_THRESHOLD="$2"; shift 2 ;;
	  *) echo "Unknown option: $1"; usage ;;
  esac
done

log() {
	echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

check_cpu() {
  local cpu_idle cpu_usage
  cpu_idle=$(top -bn1 | grep "Cpu(s)" | awk '{print $8}' | cut -d'%' -f1)
  cpu_usage=$(echo "100 - $cpu_idle" | bc | cut -d'.' -f1)
  if (( cpu_usage > CPU_THRESHOLD )); then
    log "WARNING: CPU usage at ${cpu_usage}% (threshold: ${CPU_THRESHOLD}%)"
  else
    log "OK: CPU usage at ${cpu_usage}%"
  fi
}

check_memory() {
  local mem_usage
  mem_usage=$(free | awk '/Mem:/ {printf "%.0f", $3/$2 * 100}')
  if (( mem_usage > MEM_THRESHOLD )); then
    log "WARNING: Memory usage at ${mem_usage}% (threshold: ${MEM_THRESHOLD}%)"
  else
    log "OK: Memory usage at ${mem_usage}%"
  fi
}

check_disk() {
  local disk_usage
  disk_usage=$(df / | awk 'NR==2 {print $5}' | tr -d '%')
  if (( disk_usage > DISK_THRESHOLD )); then
    log "WARNING: Disk usage at ${disk_usage}% (threshold: ${DISK_THRESHOLD}%)"
  else
    log "OK: Disk usage at ${disk_usage}%"
  fi
}

log "--- Running system check ---"
check_cpu
check_memory
check_disk
        
