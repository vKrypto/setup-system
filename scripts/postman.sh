#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=helpers.sh
source "$SCRIPT_DIR/helpers.sh"

require_ubuntu

if [[ -x /opt/Postman/Postman ]] || command -v postman >/dev/null 2>&1; then
  echo "[postman] Postman already installed. Skipping."
  exit 0
fi

section "Installing Postman (latest)"

case "${ARCH}" in
  amd64) POSTMAN_URL="https://dl.pstmn.io/download/latest/linux_64" ;;
  arm64) POSTMAN_URL="https://dl.pstmn.io/download/latest/linux_arm64" ;;
  *)
    echo "[postman] Unsupported architecture: ${ARCH}. Skipping."
    exit 0
    ;;
esac

POSTMAN_TARBALL="/tmp/postman.tar.gz"

echo "[postman] Downloading Postman..."
wget -q "$POSTMAN_URL" -O "$POSTMAN_TARBALL"

echo "[postman] Extracting to /opt/Postman..."
run_as_root rm -rf /opt/Postman
run_as_root tar -xzf "$POSTMAN_TARBALL" -C /opt
rm -f "$POSTMAN_TARBALL"

run_as_root ln -sf /opt/Postman/Postman /usr/local/bin/postman

POSTMAN_ICON="$(find /opt/Postman -iname 'icon.png' 2>/dev/null | head -n1)"
POSTMAN_ICON="${POSTMAN_ICON:-/opt/Postman/app/resources/app/assets/icon.png}"

run_as_root tee /usr/share/applications/postman.desktop >/dev/null <<EOF
[Desktop Entry]
Name=Postman
Comment=API development environment
Exec=/opt/Postman/Postman %U
Icon=${POSTMAN_ICON}
Terminal=false
Type=Application
Categories=Development;
EOF

echo "[postman] Verifying installation..."
[[ -x /opt/Postman/Postman ]] && echo "[postman] Postman installed at /opt/Postman (run: postman)." || echo "[postman] WARNING: Postman binary not found after install."
