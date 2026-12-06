#!/bin/bash
set -euo pipefail

CONFIG_FILE=$1

if [[ ! -r "$CONFIG_FILE" ]]; then
    echo "Cannot read config file: $CONFIG_FILE" >&2
    exit 1
fi

install -Dm0755 /build/flatpak-manager.sh /usr/libexec/flatpak-manager.sh
install -Dm0644 /build/flatpak-manager.service /usr/lib/systemd/system/flatpak-manager.service

mkdir -p /etc/flatpak/remotes.d
curl --retry 3 -Lo /etc/flatpak/remotes.d/flathub.flatpakrepo https://dl.flathub.org/repo/flathub.flatpakrepo

systemctl disable flatpak-add-fedora-repos.service
rm -f /usr/lib/systemd/system/flatpak-add-fedora-repos.service

FLATPAKS=$(yq -r '.flatpaks[]' "$CONFIG_FILE")
mkdir -p /usr/share/flatpak-manager
printf '%s\n' "$FLATPAKS" > /usr/share/flatpak-manager/flatpaks.txt

systemctl enable flatpak-manager.service
