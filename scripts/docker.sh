#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=helpers.sh
source "$SCRIPT_DIR/helpers.sh"

require_ubuntu

if command -v docker >/dev/null 2>&1; then
  echo "[docker] Docker already installed: $(docker --version). Skipping."
  echo "[docker] Running VS Code installer..."
  bash "$SCRIPT_DIR/vscode.sh"
  exit 0
fi

section "Installing Docker Engine + Compose + Buildx"
apt_install ca-certificates curl

for pkg in docker.io docker-doc docker-compose docker-compose-v2 podman-docker containerd runc; do
  run_as_root apt remove -y "$pkg" 2>/dev/null || true
done

run_as_root install -m 0755 -d /etc/apt/keyrings

run_as_root curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
  -o /etc/apt/keyrings/docker.asc

run_as_root chmod a+r /etc/apt/keyrings/docker.asc

run_as_root tee /etc/apt/sources.list.d/docker.sources >/dev/null <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: ${CODENAME}
Components: stable
Architectures: ${ARCH}
Signed-By: /etc/apt/keyrings/docker.asc
EOF

run_as_root apt update

apt_install \
  docker-ce \
  docker-ce-cli \
  containerd.io \
  docker-buildx-plugin \
  docker-compose-plugin

run_as_root systemctl enable docker
run_as_root systemctl start docker

if [[ "$EUID" -ne 0 ]]; then
  run_as_root usermod -aG docker "$(id -un)"
fi

echo "[docker] Docker installed successfully."
echo "[docker] Running VS Code installer..."
bash "$SCRIPT_DIR/vscode.sh"
