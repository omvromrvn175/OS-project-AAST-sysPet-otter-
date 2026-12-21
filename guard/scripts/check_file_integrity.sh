#!/usr/bin/env bash
# Hash only explicitly configured files. Default paths are local Linux account databases (read-only).
set -euo pipefail
DATA_DIR=${DATA_DIR:-/data}
BASELINE="$DATA_DIR/files.sha256"
EVENTS="$DATA_DIR/security_events.jsonl"
WATCH_PATHS=${GUARD_WATCH_PATHS:-"/etc/passwd /etc/group"}
mkdir -p "$DATA_DIR"

hashes=$(for path in $WATCH_PATHS; do
  if [[ -f "$path" && -r "$path" ]]; then sha256sum "$path"; fi
done)

if [[ ! -e "$BASELINE" ]]; then
  printf '%s\n' "$hashes" > "$BASELINE"
  exit 0
fi

if ! diff -q "$BASELINE" <(printf '%s\n' "$hashes") >/dev/null 2>&1; then
  printf '{"timestamp":"%s","check":"file_integrity","severity":"warning","event_type":"watched_file_changed","subject":"configured_watch_list","message":"A watched file hash differs from its saved baseline."}\n' \
    "$(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$EVENTS"
  printf '%s\n' "$hashes" > "$BASELINE"
fi
