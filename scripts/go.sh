#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=helpers.sh
source "$SCRIPT_DIR/helpers.sh"

if [[ -d /usr/local/go ]]; then
  echo "[go] Go already installed: $(/usr/local/go/bin/go version 2>/dev/null). Skipping."
  exit 0
fi

section "Installing latest Go"

GO_VERSION="$(curl -fsSL https://go.dev/VERSION?m=text | head -n1)"
echo "Latest Go: $GO_VERSION"

case "$(uname -m)" in
  x86_64)
    GO_ARCH="amd64"
    ;;
  aarch64|arm64)
    GO_ARCH="arm64"
    ;;
  *)
    echo "Unsupported Go architecture: $(uname -m)"
    exit 1
    ;;
esac

GO_TARBALL="${GO_VERSION}.linux-${GO_ARCH}.tar.gz"

wget -q "https://go.dev/dl/${GO_TARBALL}" \
  -O "/tmp/${GO_TARBALL}"

run_as_root rm -rf /usr/local/go
run_as_root tar -C /usr/local -xzf "/tmp/${GO_TARBALL}"

if ! grep -q '/usr/local/go/bin' "$HOME/.bashrc"; then
  cat >> "$HOME/.bashrc" <<'EOF'

# Go
export PATH="/usr/local/go/bin:$HOME/go/bin:$PATH"
EOF
fi

export PATH="/usr/local/go/bin:$HOME/go/bin:$PATH"
