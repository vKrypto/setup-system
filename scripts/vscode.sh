#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=helpers.sh
source "$SCRIPT_DIR/helpers.sh"

require_ubuntu

if command -v code >/dev/null 2>&1 || dpkg -s code >/dev/null 2>&1; then
  echo "[vscode] VS Code already installed: $(code --version 2>/dev/null | head -1). Skipping."
  exit 0
fi

section "Installing Visual Studio Code (code CLI)"

echo "[vscode] Adding Microsoft GPG key..."
wget -qO- https://packages.microsoft.com/keys/microsoft.asc \
  | gpg --dearmor > /tmp/packages.microsoft.gpg

run_as_root install -D -o root -g root -m 644 \
  /tmp/packages.microsoft.gpg \
  /etc/apt/keyrings/packages.microsoft.gpg

rm -f /tmp/packages.microsoft.gpg
echo "[vscode] GPG key installed."

echo "[vscode] Adding VS Code apt repository..."
run_as_root tee /etc/apt/sources.list.d/vscode.list >/dev/null <<EOF
deb [arch=${ARCH} signed-by=/etc/apt/keyrings/packages.microsoft.gpg] https://packages.microsoft.com/repos/code stable main
EOF
echo "[vscode] Repository added."

echo "[vscode] Updating apt cache..."
run_as_root apt update

echo "[vscode] Installing VS Code..."
apt_install code

echo "[vscode] Verifying installation..."
code --version && echo "[vscode] 'code' CLI is available." || echo "[vscode] WARNING: 'code' command not found after install."
