#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=helpers.sh
source "$SCRIPT_DIR/helpers.sh"

if [[ -d "$HOME/.pyenv" ]]; then
  export PYENV_ROOT="$HOME/.pyenv"
  export PATH="$PYENV_ROOT/bin:$PATH"
  eval "$(pyenv init - bash)"
  echo "[python] pyenv already installed: $(pyenv version 2>/dev/null). Skipping."
  exit 0
fi

section "Installing latest Python via pyenv"

apt_install \
  python3 \
  python3-pip \
  python3-venv \
  python3-dev \
  make \
  libssl-dev \
  zlib1g-dev \
  libbz2-dev \
  libreadline-dev \
  libsqlite3-dev \
  llvm \
  libncursesw5-dev \
  xz-utils \
  tk-dev \
  libxml2-dev \
  libxmlsec1-dev \
  libffi-dev \
  liblzma-dev

if [[ ! -d "$HOME/.pyenv" ]]; then
  curl -fsSL https://pyenv.run | bash
else
  git -C "$HOME/.pyenv" pull || true
fi

if ! grep -q 'PYENV_ROOT' "$HOME/.bashrc"; then
  cat >> "$HOME/.bashrc" <<'EOF'

# pyenv
export PYENV_ROOT="$HOME/.pyenv"
[[ -d "$PYENV_ROOT/bin" ]] && export PATH="$PYENV_ROOT/bin:$PATH"
eval "$(pyenv init - bash)"
EOF
fi

export PYENV_ROOT="$HOME/.pyenv"
export PATH="$PYENV_ROOT/bin:$PATH"
eval "$(pyenv init - bash)"

LATEST_PYTHON="$(pyenv install -l | sed 's/^ *//' | grep -E '^3\.[0-9]+\.[0-9]+$' | tail -1)"
LEGACY_PYTHON="$(pyenv install -l | sed 's/^ *//' | grep -E '^3\.6\.[0-9]+$' | tail -1)"

echo "Installing Python: $LATEST_PYTHON"
pyenv install -s "$LATEST_PYTHON"

if [[ -n "$LEGACY_PYTHON" ]]; then
  echo "Installing Python: $LEGACY_PYTHON (legacy, kept alongside $LATEST_PYTHON)"
  pyenv install -s "$LEGACY_PYTHON" || echo "[python] WARNING: $LEGACY_PYTHON failed to build (EOL release, commonly fails against modern OpenSSL). Continuing without it."
else
  echo "[python] No 3.6.x build found via pyenv; skipping legacy Python."
fi

pyenv global "$LATEST_PYTHON"

python -m pip install --upgrade pip setuptools wheel
