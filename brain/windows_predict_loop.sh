#!/usr/bin/env bash
set -euo pipefail
cd "${SYSPET_ROOT:?}"
while true; do
  s=$(cat config/settings.json)
  export CPU_WARNING_PERCENT=$(jq -r '.thresholds.cpu_warning_percent' <<< "$s")
  export MEMORY_WARNING_PERCENT=$(jq -r '.thresholds.memory_warning_percent' <<< "$s")
  export DISK_FREE_WARNING_PERCENT=$(jq -r '.thresholds.disk_free_warning_percent' <<< "$s")
  export STALE_AFTER_SECONDS=$(jq -r '.stale_after_seconds' <<< "$s")
  bash brain/scripts/predict_once.sh
  sleep 5
done
