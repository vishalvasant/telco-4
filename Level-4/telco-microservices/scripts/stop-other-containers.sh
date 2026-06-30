#!/usr/bin/env bash
# Gracefully stop containers that conflict with telco-microservices stack
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

echo "=== Stopping Hercules mainframe (if running) ==="
if [[ -x "../../mfherc.sh" ]]; then
  ../../mfherc.sh stop 2>/dev/null || true
fi

echo "=== Stopping existing telco-microservices stack ==="
docker compose down --remove-orphans 2>/dev/null || true

echo "=== Other running containers (informational) ==="
docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}' 2>/dev/null || true

echo "Done. Run: docker compose up --build -d"
