#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
DATA_DIR=${DATA_DIR:-/data}
HISTORY_FILE="$DATA_DIR/history.csv"
ALERTS_FILE="$DATA_DIR/alerts.log"
INTERVAL=${SAMPLE_INTERVAL_SECONDS:-10}
mkdir -p "$DATA_DIR"

if [[ ! -s "$HISTORY_FILE" ]]; then
  printf 'timestamp,scope,cpu_percent,mem_used_percent,disk_free_percent,net_rx_bytes_per_sec,net_tx_bytes_per_sec,load_1m,temp_c,extra_metric_name,extra_metric_value\n' > "$HISTORY_FILE"
fi

cpu_alerted=false
mem_alerted=false
disk_alerted=false
temp_alerted=false
extra_alerted=false

append_alert() {
  local metric=$1 value=$2 threshold=$3 message=$4
  printf '{"timestamp":"%s","source":"collector","severity":"warning","metric":"%s","value":%s,"threshold":%s,"message":"%s"}\n' \
    "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$metric" "$value" "$threshold" "$message" >> "$ALERTS_FILE"
}

check_threshold() {
  local value=$1 threshold=$2 metric=$3 message=$4 previous=$5
  if [[ -n "$value" ]] && awk -v v="$value" -v t="$threshold" 'BEGIN {exit !(v>=t)}'; then
    if [[ "$previous" == false ]]; then append_alert "$metric" "$value" "$threshold" "$message"; fi
    printf true
  else
    printf false
  fi
}

while true; do
  started=$(date +%s)
  row=$(SYSPET_SCOPE="${SYSPET_SCOPE:-linux-host}" bash "$SCRIPT_DIR/collect_metrics.sh")
  printf '%s\n' "$row" >> "$HISTORY_FILE"
  IFS=, read -r timestamp scope cpu memory disk rx tx load temp extra_name extra_value <<< "$row"

  cpu_alerted=$(check_threshold "$cpu" "${CPU_WARNING_PERCENT:-45}" cpu_percent "CPU crossed the configured warning level." "$cpu_alerted")
  mem_alerted=$(check_threshold "$memory" "${MEMORY_WARNING_PERCENT:-78}" mem_used_percent "Memory use crossed the configured warning level." "$mem_alerted")
  if [[ -n "$disk" ]] && awk -v v="$disk" -v t="${DISK_FREE_WARNING_PERCENT:-70}" 'BEGIN {exit !(v<=t)}'; then
    if [[ "$disk_alerted" == false ]]; then append_alert disk_free_percent "$disk" "${DISK_FREE_WARNING_PERCENT:-70}" "Free disk space fell below the configured warning level."; fi
    disk_alerted=true
  else disk_alerted=false; fi
  temp_alerted=$(check_threshold "$temp" "${TEMP_WARNING_C:-75}" temperature_c "CPU temperature crossed the configured warning level." "$temp_alerted")
  if [[ -z "$temp" && ${FEVER_USE_ACTIVITY_PROXY:-true} == true && "$extra_name" == "${FEVER_EXTRA_METRIC_NAME:-cpu_runnable_processes}" && -n "$extra_value" ]] && awk -v v="$extra_value" -v t="${FEVER_EXTRA_WARNING:-3}" 'BEGIN {exit !(v>=t)}'; then
    if [[ "$extra_alerted" == false ]]; then append_alert "$extra_name" "$extra_value" "${FEVER_EXTRA_WARNING:-3}" "The configured VM activity proxy crossed its warning level."; fi
    extra_alerted=true
  else extra_alerted=false; fi

  elapsed=$(( $(date +%s) - started ))
  if (( INTERVAL > elapsed )); then sleep "$((INTERVAL - elapsed))"; fi
done
