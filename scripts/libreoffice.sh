#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=helpers.sh
source "$SCRIPT_DIR/helpers.sh"

require_ubuntu

if command -v libreoffice >/dev/null 2>&1; then
  echo "[libreoffice] LibreOffice already installed: $(libreoffice --version 2>/dev/null | head -1). Skipping."
  exit 0
fi

section "Installing latest LibreOffice"

if [[ "${ARCH}" == "amd64" ]]; then
  echo "[libreoffice] Adding the LibreOffice PPA for the newest release..."
  apt_install software-properties-common
  run_as_root add-apt-repository -y ppa:libreoffice/ppa
  run_as_root apt update
else
  echo "[libreoffice] No PPA build for arch ${ARCH}; installing the distro's LibreOffice package instead."
fi

apt_install libreoffice

echo "[libreoffice] Verifying installation..."
libreoffice --version 2>/dev/null || echo "[libreoffice] WARNING: libreoffice not found after install."
