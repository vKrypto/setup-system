#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=helpers.sh
source "$SCRIPT_DIR/helpers.sh"

export NVM_DIR="$HOME/.nvm"

if [[ -d "$NVM_DIR" ]]; then
  # shellcheck disable=SC1091
  [[ -s "$NVM_DIR/nvm.sh" ]] && . "$NVM_DIR/nvm.sh"
  echo "[node] NVM + Node.js already installed: node $(node -v 2>/dev/null), nvm $(nvm --version 2>/dev/null). Skipping."
  exit 0
fi

section "Installing NVM + latest Node.js"
NVM_VERSION="v0.40.3"

if [[ ! -d "$NVM_DIR" ]]; then
  curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/${NVM_VERSION}/install.sh" | bash
else
  git -C "$NVM_DIR" fetch --tags
  git -C "$NVM_DIR" checkout "$NVM_VERSION" || true
fi

# shellcheck disable=SC1091
[[ -s "$NVM_DIR/nvm.sh" ]] && . "$NVM_DIR/nvm.sh"

nvm install node
nvm alias default node
nvm use default

npm install -g npm@latest
