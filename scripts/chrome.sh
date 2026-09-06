#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=helpers.sh
source "$SCRIPT_DIR/helpers.sh"

require_ubuntu

if command -v google-chrome >/dev/null 2>&1 || dpkg -s google-chrome-stable >/dev/null 2>&1; then
  echo "[chrome] Google Chrome already installed: $(google-chrome --version 2>/dev/null). Skipping."
  exit 0
fi

section "Installing Google Chrome (stable)"

if [[ "${ARCH}" != "amd64" ]]; then
  echo "[chrome] Google's .deb only supports amd64. Current arch: ${ARCH}. Skipping."
  exit 0
fi

CHROME_DEB="/tmp/google-chrome-stable_current_amd64.deb"

echo "[chrome] Downloading latest stable build..."
wget -q "https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb" -O "$CHROME_DEB"

run_as_root apt install -y "$CHROME_DEB" || run_as_root apt --fix-broken install -y

rm -f "$CHROME_DEB"

echo "[chrome] Verifying installation..."
google-chrome --version 2>/dev/null && echo "[chrome] Google Chrome installed." || echo "[chrome] WARNING: google-chrome not found after install."
