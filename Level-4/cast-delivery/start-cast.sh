#!/bin/bash
# Level-4 Telco → CAST Imaging (self-hosted Console path).
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"

die() { echo "ERROR: $*" >&2; exit 1; }

command -v docker >/dev/null 2>&1 || die "docker not found"

echo "=== Level-4 Telco Tier-4 → CAST Imaging ==="
echo ""

"$HERE/prepare-source-zip.sh"
ZIP="$HERE/packages/telco-tier4-cast-source.zip"

if [[ -z "${CAST_EXTEND_API_KEY:-}" ]]; then
  echo ""
  echo "For CAST Imaging Cloud (recommended), use:"
  echo "  ./run-docker-analyzer.sh"
  echo ""
  echo "For self-hosted CAST Console, set CAST_EXTEND_API_KEY and run:"
  echo "  ./install-cast-imaging.sh"
  echo ""
  echo "Source ZIP ready:"
  echo "  $ZIP"
  exit 0
fi

"$HERE/install-cast-imaging.sh"

echo ""
echo "=== Upload TELCO-TIER4 to CAST Console ==="
echo ""
echo "  1. Open:  http://localhost:8090/home/applications"
echo "  2. Delete CardDemo if still present (free tier = 1 app)"
echo "  3. Onboard application → Name: TELCO-TIER4"
echo "  4. Upload: $ZIP"
echo "  5. Run Fast Scan → Run analysis → Publish to CAST Imaging"
echo ""

command -v open >/dev/null 2>&1 && open "http://localhost:8090/home/applications" || true
