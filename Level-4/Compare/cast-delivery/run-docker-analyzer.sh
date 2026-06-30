#!/bin/bash
# Run CAST Imaging Docker analyzer on Level-4 Telco Tier-4 (uploads to CAST Imaging Cloud).
# Docs: https://doc.castsoftware.com/imagingexpress/how-to/docker-analyzer/
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
LEVEL4="$(cd "$HERE/.." && pwd)"
WORKSPACE="$(cd "$LEVEL4/.." && pwd)"

SOURCE_PATH="${SOURCE_PATH:-$LEVEL4/TELCO-MAINFRAME-DEMO-TIER4}"
CACHE_PATH="${CACHE_PATH:-$HERE/cast-cache}"
RESULT_PATH="${RESULT_PATH:-$HERE/cast-results}"
CAST_KEY_FILE="${CAST_KEY_FILE:-$WORKSPACE/CAST.txt}"
CARDEMO_CACHE="$WORKSPACE/aws-mainframe-modernization-carddemo/cast-delivery/cast-cache"

if [[ ! -d "$CACHE_PATH" || -z "$(ls -A "$CACHE_PATH" 2>/dev/null)" ]] && [[ -d "$CARDEMO_CACHE" ]]; then
  CACHE_PATH="$CARDEMO_CACHE"
fi

if [[ -z "${CAST_IMAGING_API_KEY:-}" && -z "${CAST_EXTEND_API_KEY:-}" && -f "$CAST_KEY_FILE" ]]; then
  API_KEY="$(tr -d '[:space:]' < "$CAST_KEY_FILE")"
else
  API_KEY="${CAST_IMAGING_API_KEY:-${CAST_EXTEND_API_KEY:-}}"
fi

APP_NAME="${APP_NAME:-TELCO-TIER4}"
TENANT="${CAST_TENANT:-vishal1077440}"

die() { echo "ERROR: $*" >&2; exit 1; }

[[ -d "$SOURCE_PATH" ]] || die "Source not found: $SOURCE_PATH"
[[ -n "$API_KEY" ]] || die "Set CAST_IMAGING_API_KEY or place key in $CAST_KEY_FILE"

mkdir -p "$CACHE_PATH" "$RESULT_PATH"

echo "=== CAST Docker Analyzer — Level-4 Telco Tier-4 ==="
echo "  Source:  $SOURCE_PATH"
echo "  Cache:   $CACHE_PATH"
echo "  Results: $RESULT_PATH"
echo "  App:     $APP_NAME"
echo "  Tenant:  $TENANT"
echo ""
echo "NOTE: Free CAST Imaging allows 1 application. Delete CardDemo in the"
echo "      CAST Imaging portal before onboarding if you hit the app limit."
echo "      See: $HERE/MIGRATE-FROM-CARDDEMO.md"
echo ""
echo "Running analysis (may take several minutes)..."
echo ""

docker run --rm --pull always \
  -v "$SOURCE_PATH:/home/carl/extras/source" \
  -v "$CACHE_PATH:/home/carl/extras/extensions" \
  -v "$RESULT_PATH:/home/carl/extras/results" \
  castimaging/imaging-docker-analyzer:latest \
  -ak "$API_KEY" \
  -n "$APP_NAME" \
  -t "$TENANT"

echo ""
echo "Done. View results in CAST Imaging Cloud (tenant: $TENANT)."
echo "  Application: $APP_NAME"
echo "  Local artifacts: $RESULT_PATH"
