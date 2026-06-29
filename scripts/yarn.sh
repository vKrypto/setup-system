#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=helpers.sh
source "$SCRIPT_DIR/helpers.sh"

export NVM_DIR="$HOME/.nvm"
# shellcheck disable=SC1091
[[ -s "$NVM_DIR/nvm.sh" ]] && . "$NVM_DIR/nvm.sh"

if command -v yarn >/dev/null 2>&1; then
  echo "[yarn] Yarn already installed: $(yarn -v 2>/dev/null). Skipping."
  exit 0
fi

section "Installing Yarn via Corepack"

if ! command -v node >/dev/null 2>&1; then
  echo "Node.js not found. Installing Node.js first through NVM."

  if [[ ! -d "$NVM_DIR" ]]; then
    curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.3/install.sh" | bash
  fi

  # shellcheck disable=SC1091
  [[ -s "$NVM_DIR/nvm.sh" ]] && . "$NVM_DIR/nvm.sh"

  nvm install node
  nvm alias default node
  nvm use default
fi

npm install -g corepack@latest
corepack enable
corepack prepare yarn@stable --activate
