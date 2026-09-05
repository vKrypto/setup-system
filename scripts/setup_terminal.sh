#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=helpers.sh
source "$SCRIPT_DIR/helpers.sh"

BG_COLOR="#000000"
FG_COLOR="#00FF41"
PROFILE_NAME="BlackGreen"
MARKER="# black-green terminal theme"

# When run via sudo, target the real user's home — not root's
TARGET_USER="${SUDO_USER:-$(id -un)}"
TARGET_HOME="$(eval echo "~$TARGET_USER")"
BASHRC="$TARGET_HOME/.bashrc"

# -------------------------------------------------------
# Part 1: .bashrc — works in every terminal, no dbus needed
# -------------------------------------------------------
section "Configuring terminal colors in .bashrc"

if grep -q "$MARKER" "$BASHRC" 2>/dev/null; then
  echo "[terminal] .bashrc already configured. Skipping."
else
  cat >> "$BASHRC" <<'EOF'

# black-green terminal theme
# OSC escape codes set bg/fg in xterm-compatible terminals (gnome-terminal, xterm, etc.)
if [[ "$TERM" != "dumb" && -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]]; then
  printf '\033]10;#00FF41\007'   # foreground: green
  printf '\033]11;#000000\007'   # background: black
fi

# Green-colored prompt:  user@host:dir$
export PS1='\[\e[0;32m\]\u@\h\[\e[m\]:\[\e[1;32m\]\w\[\e[m\]\$ '
EOF

  echo "[terminal] .bashrc updated for user '$TARGET_USER' (${BASHRC})."
  echo "[terminal] Run 'source ~/.bashrc' or open a new terminal to activate."
fi

# -------------------------------------------------------
# Part 2: GNOME Terminal profile (optional — needs dbus)
# -------------------------------------------------------
section "Configuring GNOME Terminal profile (optional)"

# Skip on headless/server — no point configuring a GUI terminal
if [[ -z "${DISPLAY:-}" && -z "${WAYLAND_DISPLAY:-}" ]]; then
  echo "[terminal] No display detected (headless/server). Skipping GNOME Terminal profile."
  echo "[terminal] Prompt + color changes in .bashrc will apply when you open a GUI terminal."
  exit 0
fi

# If there's no dbus session, try to start one
if [[ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ]]; then
  if ! command -v dbus-launch >/dev/null 2>&1; then
    echo "[terminal] dbus-launch not found. Installing dbus-x11..."
    apt_install dbus-x11
  fi
  echo "[terminal] Starting temporary dbus session..."
  eval "$(dbus-launch --sh-syntax)"
fi

# Skip if profile already exists
if gsettings get org.gnome.Terminal.ProfilesList list 2>/dev/null | grep -q "$PROFILE_NAME"; then
  echo "[terminal] GNOME Terminal '$PROFILE_NAME' profile already exists. Skipping."
  exit 0
fi

echo "[terminal] Creating GNOME Terminal profile: $PROFILE_NAME"
NEW_UUID="$(uuidgen)"

CURRENT_LIST="$(gsettings get org.gnome.Terminal.ProfilesList list 2>/dev/null || echo "[]")"
if [[ "$CURRENT_LIST" == "@as []" || "$CURRENT_LIST" == "[]" ]]; then
  UPDATED_LIST="['$NEW_UUID']"
else
  UPDATED_LIST="$(echo "$CURRENT_LIST" | sed "s/]$/, '$NEW_UUID']/")"
fi

gsettings set org.gnome.Terminal.ProfilesList list "$UPDATED_LIST"

PROFILE_PATH="org.gnome.Terminal.Legacy.Profile:/org/gnome/terminal/legacy/profiles:/:${NEW_UUID}/"

gsettings set "$PROFILE_PATH" visible-name              "$PROFILE_NAME"
gsettings set "$PROFILE_PATH" use-theme-colors          false
gsettings set "$PROFILE_PATH" background-color          "$BG_COLOR"
gsettings set "$PROFILE_PATH" foreground-color          "$FG_COLOR"
gsettings set "$PROFILE_PATH" bold-color                "$FG_COLOR"
gsettings set "$PROFILE_PATH" bold-color-same-as-fg     true
gsettings set "$PROFILE_PATH" use-transparent-background false

gsettings set org.gnome.Terminal.ProfilesList default "'$NEW_UUID'"

echo "[terminal] GNOME Terminal profile '$PROFILE_NAME' set as default."
echo "[terminal] Reopen GNOME Terminal to see the black & green theme."
