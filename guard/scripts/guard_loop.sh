#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
while true; do
  bash "$SCRIPT_DIR/check_listeners.sh"
  bash "$SCRIPT_DIR/check_file_integrity.sh"
  sleep "${GUARD_INTERVAL_SECONDS:-30}"
done
