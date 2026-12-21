#!/usr/bin/env bash
set -euo pipefail
cd "${SYSPET_ROOT:?}"
D=${DATA_DIR:?}; previous='null'; active='[]'
while true; do
  start=$(date +%s)
  s=$(cat config/settings.json)
  interval=$(jq -r '.sample_interval_seconds' <<< "$s")
  [[ $interval =~ ^[0-9]+$ ]] && ((interval>=2 && interval<=60)) || { echo 'Invalid sample interval'; exit 1; }
  args=(-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$WIN_METRICS_SCRIPT" -Temperature)
  [[ -z ${WIN_DRIVE:-} ]] || args+=(-Drive "$WIN_DRIVE")
  if raw=$(timeout 25s powershell.exe "${args[@]}" | tr -d '\r' | sed '1s/^\xef\xbb\xbf//') && jq -e '(.timestamp|type=="string") and ([.cpu_percent,.mem_used_percent,.disk_free_percent] | all(type=="number"))' <<< "$raw" >/dev/null; then
    row=$(jq -cn --argjson r "$raw" --argjson p "$previous" '
      def rate($k): if $p==null or $r[$k]==null or $p[$k]==null then null else (($r.timestamp|fromdateiso8601)-($p.timestamp|fromdateiso8601)) as $dt | if $dt>0 and $r[$k]>=$p[$k] then ((($r[$k]-$p[$k])/$dt*100|round)/100) else null end end;
      {timestamp:$r.timestamp,scope:"windows-host",cpu_percent:$r.cpu_percent,mem_used_percent:$r.mem_used_percent,disk_free_percent:$r.disk_free_percent,net_rx_bytes_per_sec:rate("rx_total"),net_tx_bytes_per_sec:rate("tx_total"),load_1m:null,temp_c:$r.temp_c,extra_metric_name:"cpu_processor_queue_length",extra_metric_value:$r.queue}')
    jq -r '[.timestamp,.scope,.cpu_percent,.mem_used_percent,.disk_free_percent,.net_rx_bytes_per_sec,.net_tx_bytes_per_sec,.load_1m,.temp_c,.extra_metric_name,.extra_metric_value]|map(if .==null then "" else tostring end)|join(",")' <<< "$row" >> "$D/history.csv"
    conditions=$(jq -cn --argjson r "$row" --argjson s "$s" '
      $s.thresholds as $t | [ {metric:"cpu_percent",value:$r.cpu_percent,threshold:$t.cpu_warning_percent,message:"Windows CPU crossed warning level."}, {metric:"mem_used_percent",value:$r.mem_used_percent,threshold:$t.memory_warning_percent,message:"Windows memory crossed warning level."}, {metric:"disk_free_percent",value:$r.disk_free_percent,threshold:$t.disk_free_warning_percent,message:"Windows free disk space is low."}, (if $r.temp_c!=null then {metric:"temp_c",value:$r.temp_c,threshold:$t.temperature_warning_c,message:"Windows CPU temperature crossed warning level."} elif $t.fever_use_activity_proxy!=false then {metric:"cpu_processor_queue_length",value:$r.extra_metric_value,threshold:$t.fever_extra_warning,message:"Windows CPU queue crossed activity threshold (not temperature)."} else empty end) ] | map(select(.value!=null and (if .metric=="disk_free_percent" then .value<=.threshold else .value>=.threshold end)))')
    jq -cn --argjson c "$conditions" --argjson a "$active" --arg ts "$(jq -r .timestamp <<< "$row")" '$c[] | . as $v | select(($a|index($v.metric))==null) | .+{timestamp:$ts,source:"windows-collector",severity:"warning"}' >> "$D/alerts.log"
    active=$(jq -c 'map(.metric)' <<< "$conditions")
    printf '%s\n' "$raw" | bash guard/scripts/windows_guard.sh
    jq -c '{scope:"windows-host",drive,temperature_enabled:true,temperature_source,guard:{listening_ports:(if .listeners==null then "unavailable" else "active" end),file_integrity:"see guard log"}}' <<< "$raw" > "$D/host-status.json.tmp"; mv "$D/host-status.json.tmp" "$D/host-status.json"
    previous=$raw
    jq -r '"\(.timestamp) CPU \(.cpu_percent)% | RAM \(.mem_used_percent)% | Free disk \(.disk_free_percent)% | Temp \(.temp_c // "N/A")"' <<< "$row"
  else echo "$(date -u +%FT%TZ) Windows sampling failed; no fabricated sample recorded." >&2; fi
  elapsed=$(( $(date +%s)-start )); sleep "$(( interval>elapsed ? interval-elapsed : 1 ))"
done
