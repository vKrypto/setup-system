#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=helpers.sh
source "$SCRIPT_DIR/helpers.sh"

require_ubuntu

# When run via sudo, target the real user's home — not root's
TARGET_USER="${SUDO_USER:-$(id -un)}"
TARGET_HOME="$(eval echo "~$TARGET_USER")"

# uuid|friendly name, from extensions.gnome.org
EXTENSIONS=(
  "Vitals@CoreCoding.com|Vitals (RAM, CPU, temperature, network, disk)"
  "InternetSpeedMeter@alshakib.dev|Internet Speed Meter"
  "cpufreq@konkor|CPUFreq (CPU frequency/governor)"
  "cputemp@tdolan21.github.io|CPU Temp (hwmon)"
)

section "Installing system monitor (RAM/CPU/temperature/network) status bar tools"

echo "[status-bar] Installing lm-sensors + GNOME Extension Manager..."
apt_install lm-sensors gnome-shell-extension-manager unzip

echo "[status-bar] Auto-detecting hardware sensors (safe defaults only)..."
run_as_root sensors-detect --auto >/dev/null 2>&1 \
  || echo "[status-bar] sensors-detect found nothing to configure (common on VMs) — temperature readings may be unavailable."

if ! command -v gnome-shell >/dev/null 2>&1; then
  echo "[status-bar] No GNOME Shell detected (headless server or a different desktop environment)."
  echo "[status-bar] lm-sensors is installed — run 'sensors' any time to read temperatures from the CLI."
  echo "[status-bar] Skipping GNOME panel extensions; they only run under GNOME Shell."
  exit 0
fi

# Skip on headless/server — no point installing GNOME Shell panel extensions
if [[ -z "${DISPLAY:-}" && -z "${WAYLAND_DISPLAY:-}" ]]; then
  echo "[status-bar] No display detected (headless/server). Skipping GNOME panel extensions."
  echo "[status-bar] lm-sensors is installed — run 'sensors' any time to read temperatures from the CLI."
  exit 0
fi

SHELL_VERSION="$(gnome-shell --version | grep -oE '[0-9]+' | head -1)"
echo "[status-bar] Detected GNOME Shell $SHELL_VERSION."

# gnome-extensions enable talks to dconf over dbus; make sure a session exists
if [[ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ]]; then
  if ! command -v dbus-launch >/dev/null 2>&1; then
    echo "[status-bar] dbus-launch not found. Installing dbus-x11..."
    apt_install dbus-x11
  fi
  echo "[status-bar] Starting temporary dbus session..."
  eval "$(dbus-launch --sh-syntax)"
fi

install_extension() {
  local uuid="$1" label="$2"
  local ext_dir="$TARGET_HOME/.local/share/gnome-shell/extensions/$uuid"

  if [[ -d "$ext_dir" ]]; then
    echo "[status-bar] $label already installed. Skipping."
    return
  fi

  echo "[status-bar] Looking up a build of $label for GNOME Shell $SHELL_VERSION..."
  local ext_info download_path
  ext_info="$(curl -fsSL "https://extensions.gnome.org/extension-info/?uuid=${uuid}&shell_version=${SHELL_VERSION}" || true)"
  download_path="$(echo "$ext_info" | grep -oE '"download_url": *"[^"]+"' | sed 's/.*"download_url": *"//;s/"$//')"

  if [[ -z "$download_path" ]]; then
    echo "[status-bar] WARNING: no build found for $label on extensions.gnome.org. Skipping."
    return
  fi

  local zip="/tmp/${uuid}.shell-extension.zip"
  wget -q "https://extensions.gnome.org${download_path}" -O "$zip"

  if ! unzip -p "$zip" metadata.json | grep -q "\"$SHELL_VERSION\""; then
    echo "[status-bar] WARNING: $label's latest published release doesn't list GNOME Shell $SHELL_VERSION as supported"
    echo "[status-bar]          (the extension's author hasn't updated it for this GNOME version). Installing anyway,"
    echo "[status-bar]          but GNOME will likely show it as unsupported and refuse to enable it."
  fi

  gnome-extensions install --force "$zip"
  gnome-extensions enable "$uuid" \
    || echo "[status-bar] Installed $label but could not enable it automatically — enable it from the Extensions app after logging back in."

  rm -f "$zip"
  echo "[status-bar] $label installed."
}

for entry in "${EXTENSIONS[@]}"; do
  install_extension "${entry%%|*}" "${entry#*|}"
done

echo "[status-bar] Done. Memory usage + system load show in the top bar by default (from Vitals)."
echo "[status-bar] Click each extension's panel icon (or run: gnome-extensions prefs <uuid>) to customize what it shows."
echo "[status-bar] Log out and back in if an icon doesn't appear immediately."
