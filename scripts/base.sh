#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=helpers.sh
source "$SCRIPT_DIR/helpers.sh"

if dpkg -s build-essential git curl >/dev/null 2>&1; then
  echo "[base] Base packages already installed. Skipping."
  exit 0
fi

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
