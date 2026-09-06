#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=helpers.sh
source "$SCRIPT_DIR/helpers.sh"

require_ubuntu

# When run via sudo, target the real user's home — not root's
TARGET_USER="${SUDO_USER:-$(id -un)}"
TARGET_HOME="$(eval echo "~$TARGET_USER")"
EXT_UUID="Vitals@CoreCoding.com"
EXT_DIR="$TARGET_HOME/.local/share/gnome-shell/extensions/$EXT_UUID"

section "Installing system monitor (RAM/CPU/temperature) status bar tools"

echo "[status-bar] Installing lm-sensors + GNOME Extension Manager..."
apt_install lm-sensors gnome-shell-extension-manager

echo "[status-bar] Auto-detecting hardware sensors (safe defaults only)..."
run_as_root sensors-detect --auto >/dev/null 2>&1 \
  || echo "[status-bar] sensors-detect found nothing to configure (common on VMs) — temperature readings may be unavailable."

if ! command -v gnome-shell >/dev/null 2>&1; then
  echo "[status-bar] No GNOME Shell detected (headless server or a different desktop environment)."
  echo "[status-bar] lm-sensors is installed — run 'sensors' any time to read temperatures from the CLI."
  echo "[status-bar] Skipping the GNOME panel extension (Vitals); it only runs under GNOME Shell."
  exit 0
fi

if [[ -d "$EXT_DIR" ]]; then
  echo "[status-bar] Vitals panel extension already installed for $TARGET_USER. Skipping."
  exit 0
fi

# Skip on headless/server — no point installing a GNOME Shell panel extension
if [[ -z "${DISPLAY:-}" && -z "${WAYLAND_DISPLAY:-}" ]]; then
  echo "[status-bar] No display detected (headless/server). Skipping the GNOME panel extension."
  echo "[status-bar] lm-sensors is installed — run 'sensors' any time to read temperatures from the CLI."
  exit 0
fi

SHELL_VERSION="$(gnome-shell --version | grep -oE '[0-9]+' | head -1)"
echo "[status-bar] Detected GNOME Shell $SHELL_VERSION. Looking up a compatible Vitals build..."

EXT_INFO="$(curl -fsSL "https://extensions.gnome.org/extension-info/?uuid=${EXT_UUID}&shell_version=${SHELL_VERSION}" || true)"
DOWNLOAD_PATH="$(echo "$EXT_INFO" | grep -oE '"download_url": *"[^"]+"' | sed 's/.*"download_url": *"//;s/"$//')"

if [[ -z "$DOWNLOAD_PATH" ]]; then
  echo "[status-bar] WARNING: no Vitals build found for GNOME Shell $SHELL_VERSION. Skipping extension install."
  exit 0
fi

VITALS_ZIP="/tmp/vitals.shell-extension.zip"
wget -q "https://extensions.gnome.org${DOWNLOAD_PATH}" -O "$VITALS_ZIP"

# gnome-extensions enable talks to dconf over dbus; make sure a session exists
if [[ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ]]; then
  if ! command -v dbus-launch >/dev/null 2>&1; then
    echo "[status-bar] dbus-launch not found. Installing dbus-x11..."
    apt_install dbus-x11
  fi
  echo "[status-bar] Starting temporary dbus session..."
  eval "$(dbus-launch --sh-syntax)"
fi

echo "[status-bar] Installing Vitals panel extension for $TARGET_USER..."
gnome-extensions install --force "$VITALS_ZIP"
gnome-extensions enable "$EXT_UUID" \
  || echo "[status-bar] Installed but could not enable automatically — enable it from the Extensions app after logging back in."

rm -f "$VITALS_ZIP"

echo "[status-bar] Vitals installed. Memory usage + system load show in the top bar by default."
echo "[status-bar] Click its panel icon (or run: gnome-extensions prefs $EXT_UUID) to pin CPU, temperature, network, etc."
echo "[status-bar] Log out and back in if the icon doesn't appear immediately."
