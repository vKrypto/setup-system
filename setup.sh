#!/usr/bin/env bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
export NEEDRESTART_MODE=a

# -----------------------------
# Helpers
# -----------------------------
ask_yes_no() {
  local prompt="$1"
  local default="${2:-n}"
  local answer

  if [[ "$default" == "y" ]]; then
    read -r -p "$prompt [Y/n]: " answer
    answer="${answer:-y}"
  else
    read -r -p "$prompt [y/N]: " answer
    answer="${answer:-n}"
  fi

  [[ "$answer" =~ ^[Yy]$ ]]
}

section() {
  echo
  echo "=================================================="
  echo "$1"
  echo "=================================================="
}

require_ubuntu() {
  . /etc/os-release

  if [[ "${ID}" != "ubuntu" ]]; then
    echo "Unsupported OS: ${ID}. This script is for Ubuntu."
    exit 1
  fi

  ARCH="$(dpkg --print-architecture)"
  CODENAME="${UBUNTU_CODENAME:-$VERSION_CODENAME}"

  echo "Ubuntu: ${PRETTY_NAME}"
  echo "Codename: ${CODENAME}"
  echo "Architecture: ${ARCH}"
}

apt_install() {
  sudo apt install -y "$@"
}

# -----------------------------
# Start
# -----------------------------
require_ubuntu

section "Choose what to install"

INSTALL_BASE=false
INSTALL_DOCKER=false
INSTALL_DOCKER_DESKTOP=false
INSTALL_PYTHON=false
INSTALL_NODE_NVM=false
INSTALL_YARN=false
INSTALL_GO=false
INSTALL_ALL=false

if ask_yes_no "Install everything?" "y"; then
  INSTALL_ALL=true
else
  ask_yes_no "Install base dev packages?" "y" && INSTALL_BASE=true
  ask_yes_no "Install Docker Engine + Docker Compose + Buildx?" "y" && INSTALL_DOCKER=true
  ask_yes_no "Install Docker Desktop? GUI only, skip on server/EC2" "n" && INSTALL_DOCKER_DESKTOP=true
  ask_yes_no "Install latest Python using pyenv?" "y" && INSTALL_PYTHON=true
  ask_yes_no "Install NVM + latest Node.js + latest npm?" "y" && INSTALL_NODE_NVM=true
  ask_yes_no "Install Yarn using Corepack?" "y" && INSTALL_YARN=true
  ask_yes_no "Install latest Go from go.dev?" "y" && INSTALL_GO=true
fi

if [[ "$INSTALL_ALL" == true ]]; then
  INSTALL_BASE=true
  INSTALL_DOCKER=true
  INSTALL_PYTHON=true
  INSTALL_NODE_NVM=true
  INSTALL_YARN=true
  INSTALL_GO=true

  if ask_yes_no "Also install Docker Desktop? GUI only, skip on server/EC2" "n"; then
    INSTALL_DOCKER_DESKTOP=true
  fi
fi

section "Selected"
echo "Base packages:        $INSTALL_BASE"
echo "Docker Engine:        $INSTALL_DOCKER"
echo "Docker Desktop:       $INSTALL_DOCKER_DESKTOP"
echo "Python pyenv:         $INSTALL_PYTHON"
echo "NVM + Node.js:        $INSTALL_NODE_NVM"
echo "Yarn/Corepack:        $INSTALL_YARN"
echo "Go:                   $INSTALL_GO"

echo
echo "Starting install. No more questions will be asked."

# -----------------------------
# Common apt update
# -----------------------------
section "Updating system"

sudo apt update
sudo apt upgrade -y

# -----------------------------
# Base packages
# -----------------------------
if [[ "$INSTALL_BASE" == true ]]; then
  section "Installing base dev packages"

  apt_install \
    ca-certificates \
    curl \
    wget \
    gnupg \
    lsb-release \
    git \
    unzip \
    zip \
    build-essential \
    software-properties-common \
    apt-transport-https \
    htop \
    net-tools \
    jq \
    vim \
    nano
fi

# -----------------------------
# Python latest via pyenv
# -----------------------------
if [[ "$INSTALL_PYTHON" == true ]]; then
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

  echo "Installing Python: $LATEST_PYTHON"
  pyenv install -s "$LATEST_PYTHON"
  pyenv global "$LATEST_PYTHON"

  python -m pip install --upgrade pip setuptools wheel
fi

# -----------------------------
# Docker Engine + Compose
# -----------------------------
if [[ "$INSTALL_DOCKER" == true ]]; then
  section "Installing Docker Engine + Compose + Buildx"

  for pkg in docker.io docker-doc docker-compose docker-compose-v2 podman-docker containerd runc; do
    sudo apt remove -y "$pkg" 2>/dev/null || true
  done

  sudo install -m 0755 -d /etc/apt/keyrings

  sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
    -o /etc/apt/keyrings/docker.asc

  sudo chmod a+r /etc/apt/keyrings/docker.asc

  sudo tee /etc/apt/sources.list.d/docker.sources >/dev/null <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: ${CODENAME}
Components: stable
Architectures: ${ARCH}
Signed-By: /etc/apt/keyrings/docker.asc
EOF

  sudo apt update

  apt_install \
    docker-ce \
    docker-ce-cli \
    containerd.io \
    docker-buildx-plugin \
    docker-compose-plugin

  sudo systemctl enable docker
  sudo systemctl start docker

  sudo usermod -aG docker "$USER"
fi

# -----------------------------
# Docker Desktop
# -----------------------------
if [[ "$INSTALL_DOCKER_DESKTOP" == true ]]; then
  section "Installing Docker Desktop"

  if [[ "${ARCH}" != "amd64" ]]; then
    echo "Docker Desktop Ubuntu .deb supports amd64/x86-64. Current arch: ${ARCH}. Skipping."
  else
    apt_install gnome-terminal

    DESKTOP_DEB="/tmp/docker-desktop-amd64.deb"

    wget -q "https://desktop.docker.com/linux/main/amd64/docker-desktop-amd64.deb" \
      -O "$DESKTOP_DEB"

    sudo apt install -y "$DESKTOP_DEB" || sudo apt --fix-broken install -y

    systemctl --user enable docker-desktop || true
  fi
fi

# -----------------------------
# NVM + Node.js
# -----------------------------
if [[ "$INSTALL_NODE_NVM" == true ]]; then
  section "Installing NVM + latest Node.js"

  export NVM_DIR="$HOME/.nvm"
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
fi

# -----------------------------
# Yarn via Corepack
# -----------------------------
if [[ "$INSTALL_YARN" == true ]]; then
  section "Installing Yarn via Corepack"

  export NVM_DIR="$HOME/.nvm"
  # shellcheck disable=SC1091
  [[ -s "$NVM_DIR/nvm.sh" ]] && . "$NVM_DIR/nvm.sh"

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
fi

# -----------------------------
# Go latest
# -----------------------------
if [[ "$INSTALL_GO" == true ]]; then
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

  sudo rm -rf /usr/local/go
  sudo tar -C /usr/local -xzf "/tmp/${GO_TARBALL}"

  if ! grep -q '/usr/local/go/bin' "$HOME/.bashrc"; then
    cat >> "$HOME/.bashrc" <<'EOF'

# Go
export PATH="/usr/local/go/bin:$HOME/go/bin:$PATH"
EOF
  fi

  export PATH="/usr/local/go/bin:$HOME/go/bin:$PATH"
fi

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