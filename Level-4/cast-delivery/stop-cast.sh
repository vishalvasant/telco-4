#!/bin/bash
# Stop self-hosted CAST Imaging Docker stack.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
CAST_DIR="$HERE/cast-imaging"

if [[ -d "$CAST_DIR/install" ]]; then
  echo "Stopping CAST Imaging containers..."
  docker ps --filter "name=cast" --format '{{.Names}}' 2>/dev/null | while read -r c; do
    docker stop "$c" 2>/dev/null || true
  done
  echo "CAST containers stopped."
else
  echo "No CAST installation found at $CAST_DIR"
fi
