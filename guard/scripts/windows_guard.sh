#!/usr/bin/env bash
# Real Windows TCP listener baseline + SHA256 of Windows hosts and local demo file.
set -euo pipefail
D=${DATA_DIR:?}; raw=$(cat); ts=$(date -u +%FT%TZ)
event(){ jq -cn --arg ts "$ts" --arg check "$1" --arg subject "$2" --arg message "$3" '{timestamp:$ts,source:"windows-guard",check:$check,event_type:$check,severity:"warning",subject:$subject,message:$message}' >> "$D/security_events.jsonl"; }
if jq -e '.listeners|type=="array"' <<< "$raw" >/dev/null; then
  jq -r '.listeners[]' <<< "$raw" | LC_ALL=C sort -u > "$D/listeners.next"
  if [[ -f $D/listeners.baseline ]]; then
    while IFS= read -r item; do [[ -z $item ]] || event new_listener "$item" "New Windows TCP listener: $item. Review if unexpected."; done < <(LC_ALL=C comm -13 "$D/listeners.baseline" "$D/listeners.next")
  fi
  mv "$D/listeners.next" "$D/listeners.baseline"
else rm -f "$D/listeners.baseline"; fi
winroot=$(jq -r '.system_root // empty' <<< "$raw")
paths=("${SYSPET_ROOT:?}/guard/demo-watch.txt")
if [[ -n $winroot ]] && hostpath=$(wslpath -u "$winroot" 2>/dev/null); then paths+=("$hostpath/System32/drivers/etc/hosts"); fi
{
  for f in "${paths[@]}"; do
    if [[ -r $f ]]; then sha256sum "$f" || true; elif [[ ! -e $f ]]; then printf 'missing  %s\n' "$f"; else printf 'unreadable  %s\n' "$f"; fi
  done
} > "$D/files.next"
if [[ -f $D/files.sha256 ]] && ! cmp -s "$D/files.sha256" "$D/files.next"; then event file_integrity watched_files 'Watched file hash or availability changed. Review the Windows hosts or demo file.'; fi
mv "$D/files.next" "$D/files.sha256"
