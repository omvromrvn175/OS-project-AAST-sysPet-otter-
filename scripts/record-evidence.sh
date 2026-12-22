#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname -- "$0")/.."
base=evidence/stress-diary/recordings
case ${1:-} in
start)
  kind=${2:?CPU, Disk or Memory}; member=${3:?member name}; workload=${4:?actual workload}; [[ $kind =~ ^(CPU|Disk|Memory)$ ]] || exit 1
  last=$(tail -n1 data/history.csv); IFS=, read -r stamp scope _ <<< "$last"; [[ $scope == windows-host ]] && (( $(date +%s)-$(date -d "$stamp" +%s) < 30 )) || { echo 'Start live Windows monitoring first'; exit 1; }
  now=$(date -u +%FT%TZ); id="$(date -u +%Y%m%dT%H%M%SZ)-$kind-$$"; dir="$base/$id"; mkdir -p "$dir"
  user=$(powershell.exe -NoProfile -Command '$env:USERNAME' | tr -d '\r'); host=$(powershell.exe -NoProfile -Command '$env:COMPUTERNAME' | tr -d '\r')
  jq -n --arg id "$id" --arg kind "$kind" --arg member "$member" --arg workload "$workload" --arg user "$user" --arg host "$host" --arg now "$now" '{id:$id,kind:$kind,member:$member,command:$workload,username:$user,hostname:$host,start_utc:$now,status:"in progress"}' > "$dir/record.json"
  { head -n1 data/history.csv; tail -n6 data/history.csv | grep -F ',windows-host,'; } > "$dir/baseline.csv"
  cat "$dir/record.json"; echo "Record ID: $id";;
finish)
  id=${2:?record ID}; [[ $id =~ ^[A-Za-z0-9_-]+$ ]] || exit 1; mood=${3:?actual mood}; cleanup=${4:?cleanup}; shot=${5:-}; dir="$base/$id"
  start=$(jq -er 'select(.status=="in progress")|.start_utc' "$dir/record.json"); end=$(date -u +%FT%TZ)
  awk -F, -v a="$start" -v b="$end" 'NR==1 || ($2=="windows-host" && $1>=a && $1<=b)' data/history.csv > "$dir/history.csv"; [[ $(wc -l < "$dir/history.csv") -gt 1 ]] || { echo 'No matching samples yet'; exit 1; }
  image=''; if [[ -n $shot ]]; then ext=${shot##*.}; [[ ${ext,,} =~ ^(png|jpg|jpeg|webp)$ ]] || exit 1; image="screenshot.${ext,,}"; cp -- "$shot" "$dir/$image"; fi
  jq --arg end "$end" --arg mood "$mood" --arg cleanup "$cleanup" --arg image "$image" '.+{end_utc:$end,observed_mood_user_reported:$mood,cleanup_user_reported:$cleanup,screenshot:$image,status:(if $image=="" then "screenshot still needed" else "recorded; verify screenshot" end)}' "$dir/record.json" > "$dir/record.tmp"; mv "$dir/record.tmp" "$dir/record.json"; echo "Saved $dir";;
*) echo 'Use start CPU "Name" "Workload" or finish ID "Actual mood" "Cleanup" [screenshot path]'; exit 1;;
esac
