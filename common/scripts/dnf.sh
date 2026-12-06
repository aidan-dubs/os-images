#!/bin/bash
set -euo pipefail

CONFIG_FILE=$1
DNF_ARGS=(--assumeyes --setopt=keepcache=1 --setopt=max_parallel_downloads=20)

dnf5 install "${DNF_ARGS[@]}" yq

read_yq_list() {
    local expression=$1
    local output
    output=$(yq -r "$expression | .[]" "$CONFIG_FILE") || return
    printf '%s' "$output"
}

DNF_REMOVE_TEXT=$(read_yq_list '.dnf.remove')
DNF_COPRS_TEXT=$(read_yq_list '.dnf.coprs')
DNF_COPR_PACKAGES_TEXT=$(read_yq_list '.dnf.copr_packages')
DNF_BASE_TEXT=$(read_yq_list '.dnf.base')
DNF_LATEX_TEXT=$(read_yq_list '.dnf.latex')
DNF_FROM_URL_TEXT=$(read_yq_list '.dnf.from_url')

mapfile -t DNF_REMOVE <<< "$DNF_REMOVE_TEXT"
mapfile -t DNF_COPRS <<< "$DNF_COPRS_TEXT"
mapfile -t DNF_COPR_PACKAGES <<< "$DNF_COPR_PACKAGES_TEXT"
mapfile -t DNF_BASE <<< "$DNF_BASE_TEXT"
mapfile -t DNF_LATEX <<< "$DNF_LATEX_TEXT"
mapfile -t DNF_FROM_URL <<< "$DNF_FROM_URL_TEXT"

dnf5 install "${DNF_ARGS[@]}" \
    "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm" \
    "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm"

dnf5 remove "${DNF_ARGS[@]}" "${DNF_REMOVE[@]}"
printf '\nexcludepkgs=%s\n' "$(IFS=,; printf '%s' "${DNF_REMOVE[*]}")" \
    >> /etc/dnf/dnf.conf

rpm --import https://packages.microsoft.com/keys/microsoft.asc

dnf5 "${DNF_ARGS[@]}" config-manager addrepo \
    --id=code \
    --save-filename=vscode \
    --set=name="Visual Studio Code" \
    --set=baseurl=https://packages.microsoft.com/yumrepos/vscode \
    --set=enabled=1 \
    --set=gpgcheck=1 \
    --set=gpgkey=https://packages.microsoft.com/keys/microsoft.asc

dnf5 "${DNF_ARGS[@]}" config-manager addrepo \
    --id=netbird \
    --save-filename=netbird \
    --set=name="netbird" \
    --set=baseurl=https://pkgs.netbird.io/yum/ \
    --set=enabled=1 \
    --set=gpgcheck=1 \
    --set=repo_gpgcheck=1 \
    --set=gpgkey=https://pkgs.netbird.io/yum/repodata/repomd.xml.key

dnf5 "${DNF_ARGS[@]}" config-manager addrepo \
    --id=google-chrome \
    --save-filename=google-chrome \
    --set=name="google-chrome" \
    --set=baseurl=https://dl.google.com/linux/chrome/rpm/stable/x86_64 \
    --set=enabled=1 \
    --set=gpgcheck=1 \
    --set=gpgkey=https://dl.google.com/linux/linux_signing_key.pub

dnf5 config-manager "${DNF_ARGS[@]}" setopt fedora-cisco-openh264.enabled=1

for copr in "${DNF_COPRS[@]}"; do
    dnf5 "${DNF_ARGS[@]}" copr enable "$copr"
done

dnf5 swap "${DNF_ARGS[@]}" ffmpeg-free ffmpeg --allowerasing

dnf5 install "${DNF_ARGS[@]}" \
    --setopt="install_weak_deps=False" \
    --exclude=PackageKit-gstreamer-plugin \
    @multimedia

mkdir -p /var/opt /usr/lib/opt
dnf5 install "${DNF_ARGS[@]}" --allowerasing "${DNF_BASE[@]}" "${DNF_COPR_PACKAGES[@]}"
for dir in /var/opt/*/; do
    [ -d "$dir" ] || continue
    name=$(basename "$dir")
    mv "$dir" "/usr/lib/opt/$name"
done

dnf5 install "${DNF_ARGS[@]}" \
    --setopt=tsflags=nodocs \
    "${DNF_LATEX[@]}"

SYSTEMD_OFFLINE=1 dnf5 install "${DNF_ARGS[@]}" \
    netbird netbird-ui network-manager-netbird
rpm -q netbird netbird-ui network-manager-netbird

dnf5 install "${DNF_ARGS[@]}" \
    --setopt=tsflags=nodocs \
    "${DNF_FROM_URL[@]}"
