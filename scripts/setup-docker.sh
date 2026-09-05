#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"

run_as_root mkdir -p /etc/docker

run_as_root tee /etc/docker/daemon.json > /dev/null <<'EOF'
{
  "log-driver": "json-file",
  "log-opts": {
    "max-size": "20m",
    "max-file": "5"
  },
  "live-restore": true,
  "storage-driver": "overlay2",
  "exec-opts": ["native.cgroupdriver=systemd"],
  "features": {
    "buildkit": true
  }
}
EOF

run_as_root dockerd --validate --config-file=/etc/docker/daemon.json
run_as_root systemctl daemon-reload
run_as_root systemctl restart docker
run_as_root systemctl status docker --no-pager