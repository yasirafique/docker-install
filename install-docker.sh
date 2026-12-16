#!/usr/bin/env bash
# Install Docker Engine on Ubuntu Server from Docker's official apt repository.
# Usage: sudo bash install-docker.sh

set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "Please run as root: sudo bash $0" >&2
    exit 1
fi

export DEBIAN_FRONTEND=noninteractive
log() { printf '\n==> %s\n' "$*"; }

log "Removing conflicting packages"
mapfile -t conflicts < <(
    { dpkg --get-selections docker.io docker-compose docker-compose-v2 docker-doc \
        docker-buildx podman-docker containerd runc 2>/dev/null || true; } |
        awk '$2 == "install" || $2 == "hold" {print $1}'
)
if (( ${#conflicts[@]} )); then
    apt-get remove -y "${conflicts[@]}"
else
    echo "None found."
fi

log "Adding Docker's GPG key"
apt-get update
apt-get install -y ca-certificates curl
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc

log "Adding Docker's apt repository"
codename=$(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}")
arch=$(dpkg --print-architecture)
tee /etc/apt/sources.list.d/docker.sources > /dev/null <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: ${codename}
Components: stable
Architectures: ${arch}
Signed-By: /etc/apt/keyrings/docker.asc
EOF

log "Installing Docker"
apt-get update
apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

log "Starting Docker"
systemctl enable --now docker

log "Verifying installation"
docker run --rm hello-world

log "Docker installed successfully"
