#!/usr/bin/env bash
# Run data modules in Ubuntu WSL so metrics describe that Linux VM, not a Docker container.
set -euo pipefail
PROJECT_ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
cd "$PROJECT_ROOT"
mkdir -p "$PROJECT_ROOT/data"

set -a
source "$PROJECT_ROOT/config/defaults.env"
set +a
export DATA_DIR="$PROJECT_ROOT/data"
export SYSPET_SCOPE=wsl-vm

if ! command -v docker >/dev/null 2>&1; then
  echo "Docker is needed only to serve the web page. Start Docker Desktop first." >&2
  exit 1
fi

child_pids=()
cleanup() {
  docker compose -f docker-compose.wsl.yml down >/dev/null 2>&1 || true
  for child in "${child_pids[@]:-}"; do kill "$child" 2>/dev/null || true; done
  for child in "${child_pids[@]:-}"; do wait "$child" 2>/dev/null || true; done
}
trap cleanup EXIT INT TERM

bash "$PROJECT_ROOT/collector/scripts/collector_loop.sh" >> "$DATA_DIR/collector.log" 2>&1 &
child_pids+=("$!")
bash "$PROJECT_ROOT/brain/scripts/predict_loop.sh" >> "$DATA_DIR/brain.log" 2>&1 &
child_pids+=("$!")
bash "$PROJECT_ROOT/guard/scripts/guard_loop.sh" >> "$DATA_DIR/guard.log" 2>&1 &
child_pids+=("$!")

echo "Collecting WSL VM metrics. Open http://localhost:8080; press Ctrl+C here to stop."
docker compose -f docker-compose.wsl.yml up
