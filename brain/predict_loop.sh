#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
while true; do
  bash "$SCRIPT_DIR/predict_once.sh"
  sleep "${PREDICT_INTERVAL_SECONDS:-30}"
done
