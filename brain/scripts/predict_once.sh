#!/usr/bin/env bash
# Compare recent samples with the preceding window; this is an explainable trend heuristic.
set -euo pipefail

DATA_DIR=${DATA_DIR:-/data}
HISTORY_FILE="$DATA_DIR/history.csv"
OUTPUT="$DATA_DIR/prediction.json"
TEMP_OUTPUT="$OUTPUT.tmp"
now=$(date -u +%Y-%m-%dT%H:%M:%SZ)

if [[ ! -s "$HISTORY_FILE" ]]; then
  printf '{"generated_at":"%s","horizon_minutes":30,"predicted_mood":"unknown","signal":"no_history","reason":"No metrics have been recorded yet.","method":"recent_window_trend","based_on_samples":0}\n' "$now" > "$TEMP_OUTPUT"
  mv "$TEMP_OUTPUT" "$OUTPUT"
  printf '30-minute trend: unknown (no_history) — No metrics have been recorded yet.\n'
  exit 0
fi

result=$(awk -F, \
  -v cpu_limit="${CPU_WARNING_PERCENT:-45}" \
  -v memory_limit="${MEMORY_WARNING_PERCENT:-78}" \
  -v disk_limit="${DISK_FREE_WARNING_PERCENT:-70}" '
  NR>1 && $3 ~ /^[0-9]+([.][0-9]+)?$/ {
    n++; cpu[n]=$3+0; memory[n]=$4+0; disk[n]=$5+0; stamp[n]=$1
  }
  END {
    if (n<6) { printf "unknown\tinsufficient_history\tAt least six valid samples are needed before the trend can be estimated.\t%d\t%s", n, (n ? stamp[n] : ""); exit }
    start=n-5; older_end=n-3; recent_start=n-2
    for(i=start;i<=older_end;i++){oc+=cpu[i]; om+=memory[i]; od+=disk[i]}
    for(i=recent_start;i<=n;i++){rc+=cpu[i]; rm+=memory[i]; rd+=disk[i]}
    oc/=3; om/=3; od/=3; rc/=3; rm/=3; rd/=3
    mood="happy"; signal="stable"; reason="Recent averages do not show a clear move toward a configured warning level."
    if (rc>=cpu_limit*0.8 && rc>oc+5) {mood="tired"; signal="rising_cpu"; reason=sprintf("Recent CPU average %.1f%% rose from %.1f%% and is approaching the %.1f%% warning level.",rc,oc,cpu_limit)}
    else if (rd<=disk_limit+3 && rd<od-1) {mood="hungry"; signal="falling_disk_space"; reason=sprintf("Recent free-disk average %.1f%% fell from %.1f%% and is near the %.1f%% warning level.",rd,od,disk_limit)}
    else if (rm>=memory_limit*0.8 && rm>om+5) {mood="worried"; signal="rising_memory"; reason=sprintf("Recent memory-use average %.1f%% rose from %.1f%% and is approaching the %.1f%% warning level.",rm,om,memory_limit)}
    else {reason=sprintf("The latest %d samples show no measured trend toward the configured warning levels.",n)}
    printf "%s\t%s\t%s\t%d\t%s", mood,signal,reason,n,stamp[n]
  }
' "$HISTORY_FILE")

IFS=$'\t' read -r mood signal reason samples latest_timestamp <<< "$result"
if [[ -z "${latest_timestamp:-}" ]]; then latest_timestamp=$now; fi
latest_epoch=$(date -u -d "$latest_timestamp" +%s 2>/dev/null || printf 0)
now_epoch=$(date -u +%s)
if (( latest_epoch == 0 || now_epoch - latest_epoch > ${STALE_AFTER_SECONDS:-30} )); then
  mood=unknown; signal=stale_data; reason="The latest metrics are stale, so no current trend prediction is available."
fi

json_reason=${reason//\\/\\\\}
json_reason=${json_reason//\"/\\\"}
printf '{"generated_at":"%s","horizon_minutes":30,"predicted_mood":"%s","signal":"%s","reason":"%s","method":"recent_three_sample_average_vs_previous_three","based_on_samples":%s}\n' \
  "$now" "$mood" "$signal" "$json_reason" "${samples:-0}" > "$TEMP_OUTPUT"
mv "$TEMP_OUTPUT" "$OUTPUT"
printf '30-minute trend: %s (%s) — %s\n' "$mood" "$signal" "$reason"
