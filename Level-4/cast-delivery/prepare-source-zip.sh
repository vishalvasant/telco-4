#!/bin/bash
# Package Level-4 Telco Tier-4 legacy source for CAST Imaging Console upload.
set -euo pipefail

LEVEL4="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$LEVEL4/TELCO-MAINFRAME-DEMO-TIER4"
OUT_DIR="$(cd "$(dirname "$0")" && pwd)/packages"
STAGING="$OUT_DIR/telco-tier4-cast-staging"
ZIP="$OUT_DIR/telco-tier4-cast-source.zip"

[[ -d "$SRC" ]] || { echo "ERROR: Source not found: $SRC" >&2; exit 1; }

rm -rf "$STAGING" "$ZIP"
mkdir -p "$STAGING"

echo "Staging Level-4 Telco source for CAST..."
for dir in BATCH ONLINE JCL VSAM DB2 COPYBOOKS REXX HLASM PLI; do
  if [[ -d "$SRC/$dir" ]]; then
    cp -R "$SRC/$dir" "$STAGING/"
    echo "  + $dir/"
  fi
done

mkdir -p "$OUT_DIR"
(cd "$STAGING" && zip -rq "$ZIP" .)

rm -rf "$STAGING"
echo "Created: $ZIP"
echo "  Upload in CAST Console → Onboard application → name: TELCO-TIER4"
