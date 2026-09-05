#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=helpers.sh
source "$SCRIPT_DIR/helpers.sh"

require_ubuntu

if dpkg -s docker-desktop >/dev/null 2>&1; then
  echo "[docker-desktop] Docker Desktop already installed. Skipping."
  exit 0
fi

section "Installing Docker Desktop"

if [[ "${ARCH}" != "amd64" ]]; then
  echo "Docker Desktop Ubuntu .deb supports amd64/x86-64. Current arch: ${ARCH}. Skipping."
  exit 0
fi

apt_install gnome-terminal

DESKTOP_DEB="/tmp/docker-desktop-amd64.deb"

wget -q "https://desktop.docker.com/linux/main/amd64/docker-desktop-amd64.deb" \
  -O "$DESKTOP_DEB"

run_as_root apt install -y "$DESKTOP_DEB" || run_as_root apt --fix-broken install -y

if [[ "$EUID" -ne 0 ]]; then
  systemctl --user enable docker-desktop || true
else
  echo "[docker-desktop] Installed. Start Desktop from a regular graphical user session."
fi
