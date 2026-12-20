#!/usr/bin/env bash
# Build and start the integrated local demo. Metrics are explicitly labelled container-scope.
set -euo pipefail
PROJECT_ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
cd "$PROJECT_ROOT"
if ! command -v docker >/dev/null 2>&1; then
  echo "Docker is required. Start Docker Desktop first, then rerun this script." >&2
  exit 1
fi
docker compose up --build
