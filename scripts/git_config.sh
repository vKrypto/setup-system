#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=helpers.sh
source "$SCRIPT_DIR/helpers.sh"

command -v git >/dev/null 2>&1 || apt_install git

# When run via sudo, configure the real user's git — not root's.
# git config --file targets this path directly, so it's correct regardless
# of which user's $HOME the current process happens to have.
TARGET_USER="${SUDO_USER:-$(id -un)}"
TARGET_HOME="$(eval echo "~$TARGET_USER")"
GITCONFIG="$TARGET_HOME/.gitconfig"

section "Configuring Git (global, for $TARGET_USER)"

git_set() { git config --file "$GITCONFIG" "$1" "$2"; }
git_get() { git config --file "$GITCONFIG" "$1" 2>/dev/null || true; }

CURRENT_NAME="$(git_get user.name)"
if [[ -n "${GIT_NAME:-}" ]]; then
  git_set user.name "$GIT_NAME"
  echo "[git] user.name set to: $GIT_NAME"
elif [[ -n "$CURRENT_NAME" ]]; then
  echo "[git] user.name already set: $CURRENT_NAME"
else
  echo "[git] user.name not set. Set it later with: git config --global user.name \"Your Name\""
fi

CURRENT_EMAIL="$(git_get user.email)"
if [[ -n "${GIT_EMAIL:-}" ]]; then
  git_set user.email "$GIT_EMAIL"
  echo "[git] user.email set to: $GIT_EMAIL"
elif [[ -n "$CURRENT_EMAIL" ]]; then
  echo "[git] user.email already set: $CURRENT_EMAIL"
else
  echo "[git] user.email not set. Set it later with: git config --global user.email \"you@example.com\""
fi

git_set credential.helper store
git_set init.defaultBranch main
git_set pull.rebase false
git_set core.editor nano
git_set color.ui auto

if [[ "$EUID" -eq 0 && "$TARGET_USER" != "root" ]]; then
  chown "$TARGET_USER":"$(id -gn "$TARGET_USER")" "$GITCONFIG"
fi

echo "[git] credential.helper=store saves credentials in plaintext at $TARGET_HOME/.git-credentials (protected only by file permissions)."
echo "[git] Global config written to $GITCONFIG."
