#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/helpers.sh
source "$SCRIPT_DIR/scripts/helpers.sh"

require_ubuntu

# When run via sudo, target the real user's home — not root's
TARGET_USER="${SUDO_USER:-$(id -un)}"
TARGET_HOME="$(eval echo "~$TARGET_USER")"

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
INSTALL_VSCODE=false
INSTALL_CHROME=false
INSTALL_POSTMAN=false
INSTALL_LIBREOFFICE=false
INSTALL_CODEX=false
INSTALL_CLAUDE_DESKTOP=false
INSTALL_STATUS_BAR=false
INSTALL_GIT_CONFIG=false
INSTALL_ALL=false
GIT_NAME=""
GIT_EMAIL=""

if ask_yes_no "Install everything?" "y"; then
  INSTALL_ALL=true
else
  ask_yes_no "Install base dev packages?" "y"                          && INSTALL_BASE=true
  ask_yes_no "Install latest Python using pyenv (+ Python 3.6)?" "y"  && INSTALL_PYTHON=true
  ask_yes_no "Install NVM + latest Node.js + latest npm?" "y"         && INSTALL_NODE_NVM=true
  ask_yes_no "Install Yarn using Corepack?" "y"                       && INSTALL_YARN=true
  ask_yes_no "Install latest Go from go.dev?" "y"                     && INSTALL_GO=true
  ask_yes_no "Set up /custom_bin tools (commit, etc.)?" "y"           && INSTALL_CUSTOM_BIN=true
  ask_yes_no "Set up black & green terminal theme?" "y"               && INSTALL_TERMINAL=true
  ask_yes_no "Install latest VS Code?" "y"                            && INSTALL_VSCODE=true
  ask_yes_no "Install latest Google Chrome?" "y"                      && INSTALL_CHROME=true
  ask_yes_no "Install latest Postman?" "y"                            && INSTALL_POSTMAN=true
  ask_yes_no "Install latest LibreOffice?" "y"                        && INSTALL_LIBREOFFICE=true
  ask_yes_no "Install ChatGPT desktop (Codex)?" "y"                   && INSTALL_CODEX=true
  ask_yes_no "Install Claude Desktop?" "y"                            && INSTALL_CLAUDE_DESKTOP=true
  ask_yes_no "Add status bar system monitors (Vitals, Internet Speed Meter, CPUFreq, CPU Temp)?" "y" && INSTALL_STATUS_BAR=true
  ask_yes_no "Configure Git (user.name/email, credential.helper store, defaults)?" "y" && INSTALL_GIT_CONFIG=true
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
  INSTALL_VSCODE=true
  INSTALL_CHROME=true
  INSTALL_POSTMAN=true
  INSTALL_LIBREOFFICE=true
  INSTALL_CODEX=true
  INSTALL_CLAUDE_DESKTOP=true
  INSTALL_STATUS_BAR=true
  INSTALL_GIT_CONFIG=true

fi

if [[ "$INSTALL_GIT_CONFIG" == true ]]; then
  read -r -p "  Git user.name (leave blank to keep existing/skip): " GIT_NAME || GIT_NAME=""
  read -r -p "  Git user.email (leave blank to keep existing/skip): " GIT_EMAIL || GIT_EMAIL=""
fi
export GIT_NAME GIT_EMAIL

# Docker is always included; declining the GUI selects the CLI setup.
INSTALL_DOCKER=true
if ask_yes_no "Install Docker Desktop? Choose No for Docker CLI only (Engine + Compose + Buildx)" "n"; then
  INSTALL_DOCKER_DESKTOP=true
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

if [[ "$INSTALL_TERMINAL" == true ]] && grep -q "black-green terminal theme" "$TARGET_HOME/.bashrc" 2>/dev/null; then
  echo "[skip] Terminal theme already configured in .bashrc."
  INSTALL_TERMINAL=false
fi

if [[ "$INSTALL_VSCODE" == true ]] && (command -v code >/dev/null 2>&1 || dpkg -s code >/dev/null 2>&1); then
  echo "[skip] VS Code already installed."
  INSTALL_VSCODE=false
fi

if [[ "$INSTALL_CHROME" == true ]] && command -v google-chrome >/dev/null 2>&1; then
  echo "[skip] Google Chrome already installed: $(google-chrome --version 2>/dev/null)."
  INSTALL_CHROME=false
fi

if [[ "$INSTALL_POSTMAN" == true ]] && { [[ -x /opt/Postman/Postman ]] || command -v postman >/dev/null 2>&1; }; then
  echo "[skip] Postman already installed."
  INSTALL_POSTMAN=false
fi

if [[ "$INSTALL_LIBREOFFICE" == true ]] && command -v libreoffice >/dev/null 2>&1; then
  echo "[skip] LibreOffice already installed."
  INSTALL_LIBREOFFICE=false
fi

if [[ "$INSTALL_CODEX" == true ]] && { command -v chatgpt >/dev/null 2>&1 || dpkg -s chatgpt >/dev/null 2>&1; }; then
  echo "[skip] ChatGPT desktop (Codex) already installed: $(dpkg-query -W -f='${Version}' chatgpt 2>/dev/null)."
  INSTALL_CODEX=false
fi

if [[ "$INSTALL_CLAUDE_DESKTOP" == true ]] && dpkg -s claude-desktop-unofficial >/dev/null 2>&1; then
  echo "[skip] Claude Desktop already installed."
  INSTALL_CLAUDE_DESKTOP=false
fi

if [[ "$INSTALL_STATUS_BAR" == true ]] \
  && [[ -d "$TARGET_HOME/.local/share/gnome-shell/extensions/Vitals@CoreCoding.com" ]] \
  && [[ -d "$TARGET_HOME/.local/share/gnome-shell/extensions/InternetSpeedMeter@alshakib.dev" ]] \
  && [[ -d "$TARGET_HOME/.local/share/gnome-shell/extensions/cpufreq@konkor" ]] \
  && [[ -d "$TARGET_HOME/.local/share/gnome-shell/extensions/cputemp@tdolan21.github.io" ]]; then
  echo "[skip] Status bar system monitor extensions already installed."
  INSTALL_STATUS_BAR=false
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
echo "VS Code:              $(_label "$INSTALL_VSCODE")"
echo "Google Chrome:        $(_label "$INSTALL_CHROME")"
echo "Postman:              $(_label "$INSTALL_POSTMAN")"
echo "LibreOffice:          $(_label "$INSTALL_LIBREOFFICE")"
echo "ChatGPT desktop:      $(_label "$INSTALL_CODEX")"
echo "Claude Desktop:       $(_label "$INSTALL_CLAUDE_DESKTOP")"
echo "Status bar monitor:   $(_label "$INSTALL_STATUS_BAR")"
echo "Git config:           $(_label "$INSTALL_GIT_CONFIG")"

echo
echo "Starting install. No more questions will be asked."

# -----------------------------
# Common apt update
# -----------------------------
section "Updating system"

run_as_root apt update
run_as_root apt upgrade -y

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
[[ "$INSTALL_VSCODE" == true ]]         && bash "$SCRIPT_DIR/scripts/vscode.sh"
[[ "$INSTALL_CHROME" == true ]]         && bash "$SCRIPT_DIR/scripts/chrome.sh"
[[ "$INSTALL_POSTMAN" == true ]]        && bash "$SCRIPT_DIR/scripts/postman.sh"
[[ "$INSTALL_LIBREOFFICE" == true ]]    && bash "$SCRIPT_DIR/scripts/libreoffice.sh"
[[ "$INSTALL_CODEX" == true ]]          && bash "$SCRIPT_DIR/scripts/codex.sh"
[[ "$INSTALL_CLAUDE_DESKTOP" == true ]] && bash "$SCRIPT_DIR/scripts/claude_desktop.sh"
[[ "$INSTALL_STATUS_BAR" == true ]]     && bash "$SCRIPT_DIR/scripts/status_bar.sh"
[[ "$INSTALL_GIT_CONFIG" == true ]]     && bash "$SCRIPT_DIR/scripts/git_config.sh"

# -----------------------------
# Final versions
# -----------------------------
section "Installed versions"

echo "Python system:"
python3 --version || true

echo "Python pyenv/global:"
python --version || true
pip --version || true
[[ -d "$HOME/.pyenv" ]] && pyenv versions || true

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

echo "VS Code:"
code --version 2>/dev/null | head -1 || true

echo "Google Chrome:"
google-chrome --version 2>/dev/null || true

echo "Postman:"
[[ -x /opt/Postman/Postman ]] && echo "installed at /opt/Postman" || true

echo "LibreOffice:"
libreoffice --version 2>/dev/null | head -1 || true

echo "ChatGPT desktop (Codex):"
dpkg-query -W -f='${Version}\n' chatgpt 2>/dev/null || true

echo "Claude Desktop:"
dpkg-query -W -f='${Version}\n' claude-desktop-unofficial 2>/dev/null || true

echo "Status bar monitors:"
for ext in Vitals@CoreCoding.com InternetSpeedMeter@alshakib.dev cpufreq@konkor cputemp@tdolan21.github.io; do
  [[ -d "$TARGET_HOME/.local/share/gnome-shell/extensions/$ext" ]] && echo "  $ext: installed"
done || true

echo "Git config ($TARGET_HOME/.gitconfig):"
git config --file "$TARGET_HOME/.gitconfig" user.name 2>/dev/null || true
git config --file "$TARGET_HOME/.gitconfig" user.email 2>/dev/null || true
git config --file "$TARGET_HOME/.gitconfig" credential.helper 2>/dev/null || true

section "Done"

echo "Run these now:"
echo
echo "source ~/.bashrc"
echo "newgrp docker"
echo
echo "Test Docker:"
echo "docker run hello-world"
