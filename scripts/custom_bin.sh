#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=helpers.sh
source "$SCRIPT_DIR/helpers.sh"

if [[ -f /custom_bin/commit ]]; then
  echo "[custom_bin] Already set up (/custom_bin/commit exists). Skipping."
  exit 0
fi

section "Setting up /custom_bin"

# -----------------------------
# Create /custom_bin directory
# -----------------------------
echo "[custom_bin] Creating /custom_bin directory..."
run_as_root mkdir -p /custom_bin
echo "[custom_bin] Directory ready."

# -----------------------------
# Write /custom_bin/commit
# -----------------------------
echo "[custom_bin] Writing commit script..."

run_as_root tee /custom_bin/commit > /dev/null <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

MESSAGE="${1:-Auto commit}"

echo ""
echo ">> Pulling latest changes to the branch..."
git pull
echo ">> Latest code fetched."

echo ""
echo ">> Creating commit for all tracked files..."
git commit -a -m "Auto Syncing: $MESSAGE"
echo ">> Commit added."

echo ""
echo ">> Syncing to remote server..."
git push
echo ">> Done."
EOF

run_as_root chmod +x /custom_bin/commit
echo "[custom_bin] /custom_bin/commit installed."

# -----------------------------
# Add /custom_bin to PATH
# -----------------------------
if grep -q '/custom_bin' "$HOME/.bashrc"; then
  echo "[custom_bin] PATH entry already exists in ~/.bashrc, skipping."
else
  cat >> "$HOME/.bashrc" <<'BASHRC'

# custom_bin — local tools
export PATH="/custom_bin:$PATH"
BASHRC
  echo "[custom_bin] Added /custom_bin to PATH in ~/.bashrc."
fi

export PATH="/custom_bin:$PATH"

section "custom_bin setup complete"
echo "Available commands:"
echo "  commit                      - auto commit with default message"
echo "  commit \"your message\"       - auto commit with custom message"
echo ""
echo "Run this to activate in current shell:"
echo "  source ~/.bashrc"
