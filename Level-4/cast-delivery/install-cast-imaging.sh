#!/bin/bash
# Download and install self-hosted CAST Imaging via Docker.
set -euo pipefail

CAST_DIR="$(cd "$(dirname "$0")" && pwd)/cast-imaging"
CAST_VERSION="${CAST_VERSION:-latest}"
API_KEY="${CAST_EXTEND_API_KEY:-}"

die() { echo "ERROR: $*" >&2; exit 1; }

[[ -n "$API_KEY" ]] || die "Set CAST_EXTEND_API_KEY (https://extend.castsoftware.com/#/profile/settings)"

command -v docker >/dev/null 2>&1 || die "docker not found"
command -v unzip >/dev/null 2>&1 || die "unzip not found"

mkdir -p "$CAST_DIR"
cd "$CAST_DIR"

if [[ ! -f cast-imaging-install.sh ]]; then
  echo "Downloading CAST Imaging $CAST_VERSION (linux_x64)..."
  curl -# -O -J \
    "https://extend.castsoftware.com/api/package/download/com.castsoftware.imaging.all.docker/${CAST_VERSION}?platform=linux_x64" \
    -H "x-nuget-apikey: ${API_KEY}" \
    -H "accept: application/octet-stream"
  ZIP_FILE="$(ls -t com.castsoftware.imaging.all.docker*.zip 2>/dev/null | awk 'NR==1{print; exit}')"
  [[ -n "$ZIP_FILE" ]] || ZIP_FILE="$(ls -t *.zip 2>/dev/null | awk 'NR==1{print; exit}')"
  [[ -n "$ZIP_FILE" ]] || die "Download failed — check API key and network"
  unzip -qo "$ZIP_FILE"
fi

[[ -f cast-imaging-install.sh ]] || die "cast-imaging-install.sh not found after extract"
chmod +x cast-imaging-install.sh

if [[ -f configuration.conf ]] && ! grep -q '^INSTALL_DIR=' configuration.conf; then
  echo "INSTALL_DIR=$CAST_DIR/install" >> configuration.conf
fi

echo "Installing CAST Imaging (all components)..."
./cast-imaging-install.sh all

echo ""
echo "CAST Imaging installed."
echo "  Console: http://localhost:8090/home/applications"
echo "  Upload:  Level-4/cast-delivery/packages/telco-tier4-cast-source.zip"
