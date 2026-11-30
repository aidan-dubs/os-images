#!/bin/bash

mkdir -p /etc/flatpak/remotes.d

curl --retry 3 -Lo /etc/flatpak/remotes.d/flathub.flatpakrepo https://dl.flathub.org/repo/flathub.flatpakrepo

systemctl disable flatpak-add-fedora-repos.service
rm -f /usr/lib/systemd/system/flatpak-add-fedora-repos.service

mkdir -p /usr/share/flatpak-manager
printf '%s\n' $FLATPAKS > /usr/share/flatpak-manager/flatpaks.txt

systemctl enable flatpak-manager.service
