#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=helpers.sh
source "$SCRIPT_DIR/helpers.sh"

require_ubuntu

if command -v chatgpt >/dev/null 2>&1 || dpkg -s chatgpt >/dev/null 2>&1; then
  echo "[codex] ChatGPT desktop (Codex) already installed: $(dpkg-query -W -f='${Version}' chatgpt 2>/dev/null). Skipping."
  exit 0
fi

section "Installing ChatGPT desktop (Codex)"

if [[ "${ARCH}" != "amd64" ]]; then
  echo "[codex] This .deb only supports amd64. Current arch: ${ARCH}. Skipping."
  exit 0
fi

CODEX_DEB="/tmp/chatgpt_amd64.deb"

echo "[codex] Downloading latest build..."
wget -q "https://persistent.oaistatic.com/codex-app-prod/linux/deb/latest/chatgpt_amd64.deb" -O "$CODEX_DEB"

run_as_root apt install -y "$CODEX_DEB" || run_as_root apt --fix-broken install -y

rm -f "$CODEX_DEB"

echo "[codex] Verifying installation..."
dpkg -s chatgpt >/dev/null 2>&1 && echo "[codex] ChatGPT desktop (Codex) installed." || echo "[codex] WARNING: package not found after install."
