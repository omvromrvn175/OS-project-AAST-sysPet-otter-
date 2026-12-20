#!/usr/bin/env bash
# Read-only listener baseline check, limited to the network namespace visible to this process.
set -euo pipefail
DATA_DIR=${DATA_DIR:-/data}
BASELINE="$DATA_DIR/listeners.baseline"
EVENTS="$DATA_DIR/security_events.jsonl"
current=$(ss -H -lntu 2>/dev/null | awk '{print $5}' | sort -u || true)
mkdir -p "$DATA_DIR"

if [[ ! -e "$BASELINE" ]]; then
  printf '%s\n' "$current" > "$BASELINE"
  exit 0
fi

if ! diff -q "$BASELINE" <(printf '%s\n' "$current") >/dev/null 2>&1; then
  printf '{"timestamp":"%s","check":"listening_ports","severity":"warning","event_type":"listener_set_changed","subject":"visible_network_namespace","message":"The listening socket set differs from its saved baseline."}\n' \
    "$(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$EVENTS"
  printf '%s\n' "$current" > "$BASELINE"
fi
