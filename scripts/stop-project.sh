#!/usr/bin/env bash
# Stop project containers without deleting the saved metrics volume.
set -euo pipefail
PROJECT_ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
cd "$PROJECT_ROOT"
docker compose down
