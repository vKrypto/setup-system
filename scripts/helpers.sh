#!/usr/bin/env bash

export DEBIAN_FRONTEND=noninteractive
export NEEDRESTART_MODE=a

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
