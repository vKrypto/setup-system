#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=helpers.sh
source "$SCRIPT_DIR/helpers.sh"

require_ubuntu

# Anthropic does not publish a Linux apt repo meant for direct scripted use, so
# this uses the community "claude-desktop-debian" project's apt mirror, which
# repackages Anthropic's official .deb byte-for-byte (app.asar is untouched)
# and adds a small Linux launcher: https://github.com/aaddrick/claude-desktop-debian
if command -v claude-desktop-unofficial >/dev/null 2>&1 || dpkg -s claude-desktop-unofficial >/dev/null 2>&1; then
  echo "[claude-desktop] Claude Desktop already installed: $(dpkg-query -W -f='${Version}' claude-desktop-unofficial 2>/dev/null). Skipping."
  exit 0
fi

section "Installing Claude Desktop"

if [[ "${ARCH}" != "amd64" && "${ARCH}" != "arm64" ]]; then
  echo "[claude-desktop] Unsupported architecture: ${ARCH}. Skipping."
  exit 0
fi

echo "[claude-desktop] Adding claude-desktop-debian apt repository..."
wget -qO- https://pkg.claude-desktop-debian.dev/KEY.gpg \
  | gpg --dearmor > /tmp/claude-desktop-unofficial.gpg

run_as_root install -D -o root -g root -m 644 \
  /tmp/claude-desktop-unofficial.gpg \
  /usr/share/keyrings/claude-desktop-unofficial.gpg

rm -f /tmp/claude-desktop-unofficial.gpg

run_as_root tee /etc/apt/sources.list.d/claude-desktop-unofficial.list >/dev/null <<EOF
deb [signed-by=/usr/share/keyrings/claude-desktop-unofficial.gpg arch=amd64,arm64] https://pkg.claude-desktop-debian.dev stable main
EOF

run_as_root apt update
apt_install claude-desktop-unofficial

echo "[claude-desktop] Verifying installation..."
dpkg -s claude-desktop-unofficial >/dev/null 2>&1 \
  && echo "[claude-desktop] Claude Desktop installed. Launch with: claude-desktop-unofficial" \
  || echo "[claude-desktop] WARNING: package not found after install."
