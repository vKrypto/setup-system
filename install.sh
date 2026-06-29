#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/helpers.sh
source "$SCRIPT_DIR/scripts/helpers.sh"

require_ubuntu

# -----------------------------
# Choose what to install
# -----------------------------
section "Choose what to install"

INSTALL_BASE=false
INSTALL_DOCKER=false
INSTALL_DOCKER_DESKTOP=false
INSTALL_PYTHON=false
INSTALL_NODE_NVM=false
INSTALL_YARN=false
INSTALL_GO=false
INSTALL_CUSTOM_BIN=false
INSTALL_TERMINAL=false
INSTALL_ALL=false

if ask_yes_no "Install everything?" "y"; then
  INSTALL_ALL=true
else
  ask_yes_no "Install base dev packages?" "y"                          && INSTALL_BASE=true
  ask_yes_no "Install Docker Engine + Docker Compose + Buildx?" "y"   && INSTALL_DOCKER=true
  ask_yes_no "Install Docker Desktop? GUI only, skip on server/EC2" "n" && INSTALL_DOCKER_DESKTOP=true
  ask_yes_no "Install latest Python using pyenv?" "y"                 && INSTALL_PYTHON=true
  ask_yes_no "Install NVM + latest Node.js + latest npm?" "y"         && INSTALL_NODE_NVM=true
  ask_yes_no "Install Yarn using Corepack?" "y"                       && INSTALL_YARN=true
  ask_yes_no "Install latest Go from go.dev?" "y"                     && INSTALL_GO=true
  ask_yes_no "Set up /custom_bin tools (commit, etc.)?" "y"           && INSTALL_CUSTOM_BIN=true
  ask_yes_no "Set up black & green terminal theme?" "y"               && INSTALL_TERMINAL=true
fi

if [[ "$INSTALL_ALL" == true ]]; then
  INSTALL_BASE=true
  INSTALL_DOCKER=true
  INSTALL_PYTHON=true
  INSTALL_NODE_NVM=true
  INSTALL_YARN=true
  INSTALL_GO=true
  INSTALL_CUSTOM_BIN=true
  INSTALL_TERMINAL=true

  if ask_yes_no "Also install Docker Desktop? GUI only, skip on server/EC2" "n"; then
    INSTALL_DOCKER_DESKTOP=true
  fi
fi

# -----------------------------
# Auto-skip already installed tools
# -----------------------------
section "Checking for already installed tools"

_label() {
  if [[ "$1" == true ]]; then echo "install"; else echo "skip"; fi
}

if [[ "$INSTALL_BASE" == true ]] && dpkg -s build-essential git curl >/dev/null 2>&1; then
  echo "[skip] Base packages already installed."
  INSTALL_BASE=false
fi

if [[ "$INSTALL_PYTHON" == true ]] && [[ -d "$HOME/.pyenv" ]]; then
  export PYENV_ROOT="$HOME/.pyenv"
  export PATH="$PYENV_ROOT/bin:$PATH"
  eval "$(pyenv init - bash)" 2>/dev/null || true
  echo "[skip] pyenv already installed: $(pyenv version 2>/dev/null || echo 'found')."
  INSTALL_PYTHON=false
fi

if [[ "$INSTALL_DOCKER" == true ]] && command -v docker >/dev/null 2>&1; then
  echo "[skip] Docker already installed: $(docker --version)."
  INSTALL_DOCKER=false
fi

if [[ "$INSTALL_DOCKER_DESKTOP" == true ]] && dpkg -s docker-desktop >/dev/null 2>&1; then
  echo "[skip] Docker Desktop already installed."
  INSTALL_DOCKER_DESKTOP=false
fi

if [[ "$INSTALL_NODE_NVM" == true ]] && [[ -d "$HOME/.nvm" ]]; then
  export NVM_DIR="$HOME/.nvm"
  # shellcheck disable=SC1091
  [[ -s "$NVM_DIR/nvm.sh" ]] && . "$NVM_DIR/nvm.sh"
  echo "[skip] NVM + Node.js already installed: node $(node -v 2>/dev/null), nvm $(nvm --version 2>/dev/null)."
  INSTALL_NODE_NVM=false
fi

if [[ "$INSTALL_YARN" == true ]] && command -v yarn >/dev/null 2>&1; then
  echo "[skip] Yarn already installed: $(yarn -v 2>/dev/null)."
  INSTALL_YARN=false
fi

if [[ "$INSTALL_GO" == true ]] && [[ -d /usr/local/go ]]; then
  echo "[skip] Go already installed: $(/usr/local/go/bin/go version 2>/dev/null)."
  INSTALL_GO=false
fi

if [[ "$INSTALL_CUSTOM_BIN" == true ]] && [[ -f /custom_bin/commit ]]; then
  echo "[skip] /custom_bin already set up."
  INSTALL_CUSTOM_BIN=false
fi

TARGET_HOME="$(eval echo "~${SUDO_USER:-$USER}")"
if [[ "$INSTALL_TERMINAL" == true ]] && grep -q "black-green terminal theme" "$TARGET_HOME/.bashrc" 2>/dev/null; then
  echo "[skip] Terminal theme already configured in .bashrc."
  INSTALL_TERMINAL=false
fi

section "Selected"
echo "Base packages:        $(_label "$INSTALL_BASE")"
echo "Docker Engine:        $(_label "$INSTALL_DOCKER")"
echo "Docker Desktop:       $(_label "$INSTALL_DOCKER_DESKTOP")"
echo "Python pyenv:         $(_label "$INSTALL_PYTHON")"
echo "NVM + Node.js:        $(_label "$INSTALL_NODE_NVM")"
echo "Yarn/Corepack:        $(_label "$INSTALL_YARN")"
echo "Go:                   $(_label "$INSTALL_GO")"
echo "Custom bin tools:     $(_label "$INSTALL_CUSTOM_BIN")"
echo "Terminal theme:       $(_label "$INSTALL_TERMINAL")"

echo
echo "Starting install. No more questions will be asked."

# -----------------------------
# Common apt update
# -----------------------------
section "Updating system"

sudo apt update
sudo apt upgrade -y

# -----------------------------
# Run installers
# -----------------------------
[[ "$INSTALL_BASE" == true ]]           && bash "$SCRIPT_DIR/scripts/base.sh"
[[ "$INSTALL_PYTHON" == true ]]         && bash "$SCRIPT_DIR/scripts/python.sh"
[[ "$INSTALL_DOCKER" == true ]]         && bash "$SCRIPT_DIR/scripts/docker.sh"
[[ "$INSTALL_DOCKER_DESKTOP" == true ]] && bash "$SCRIPT_DIR/scripts/docker_desktop.sh"
[[ "$INSTALL_NODE_NVM" == true ]]       && bash "$SCRIPT_DIR/scripts/node.sh"
[[ "$INSTALL_YARN" == true ]]           && bash "$SCRIPT_DIR/scripts/yarn.sh"
[[ "$INSTALL_GO" == true ]]             && bash "$SCRIPT_DIR/scripts/go.sh"
[[ "$INSTALL_CUSTOM_BIN" == true ]]     && bash "$SCRIPT_DIR/scripts/custom_bin.sh"
[[ "$INSTALL_TERMINAL" == true ]]       && bash "$SCRIPT_DIR/scripts/setup_terminal.sh"

# -----------------------------
# Final versions
# -----------------------------
section "Installed versions"

echo "Python system:"
python3 --version || true

echo "Python pyenv/global:"
python --version || true
pip --version || true

echo "Docker:"
docker --version || true
docker compose version || true
docker buildx version || true

echo "Node/NPM/NVM:"
export NVM_DIR="$HOME/.nvm"
# shellcheck disable=SC1091
[[ -s "$NVM_DIR/nvm.sh" ]] && . "$NVM_DIR/nvm.sh"
node -v || true
npm -v || true
nvm --version || true

echo "Yarn:"
yarn -v || true

echo "Go:"
export PATH="/usr/local/go/bin:$HOME/go/bin:$PATH"
go version || true

section "Done"

echo "Run these now:"
echo
echo "source ~/.bashrc"
echo "newgrp docker"
echo
echo "Test Docker:"
echo "docker run hello-world"
