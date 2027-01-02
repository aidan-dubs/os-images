#!/bin/bash
set -euo pipefail

CONFIG_FILE=$1
DNF_ARGS=(--assumeyes --setopt=keepcache=1 --setopt=max_parallel_downloads=20)

dnf5 install "${DNF_ARGS[@]}" yq 'dnf5-command(config-manager)'

read_yq_list() {
    local expression=$1
    local output
    output=$(yq -r "$expression | .[]" "$CONFIG_FILE") || return
    printf '%s' "$output"
}

DNF_REMOVE=($(yq -r '.dnf.remove | .[]' $CONFIG_FILE))
DNF_COPRS=($(yq -r '.dnf.coprs | .[]' $CONFIG_FILE))
DNF_COPR_PACKAGES=($(yq -r '.dnf.copr_packages | .[]' $CONFIG_FILE))
DNF_BASE=($(yq -r '.dnf.base | .[]' $CONFIG_FILE))
DNF_LATEX=($(yq -r '.dnf.latex | .[]' $CONFIG_FILE))
DNF_FROM_URL=($(yq -r '.dnf.from_url | .[]' $CONFIG_FILE))

releasever="$(rpm --eval '%{fedora}')"
basearch="$(uname -m)"

dnf5 install "${DNF_ARGS[@]}" \
    "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm" \
    "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm"

if ((${#DNF_REMOVE[@]})); then
    dnf5 remove "${DNF_ARGS[@]}" "${DNF_REMOVE[@]}"
    printf '\nexcludepkgs=%s\n' "$(IFS=,; printf '%s' "${DNF_REMOVE[*]}")" \
        >> /etc/dnf/dnf.conf
fi

rpm --import https://packages.microsoft.com/keys/microsoft.asc

dnf5 "${DNF_ARGS[@]}" config-manager addrepo \
    --id=terra \
    --save-filename=terra \
    --set=name="Terra ${releasever}" \
    --set=metalink="https://tetsudou.fyralabs.com/metalink?repo=terra${releasever}&arch=${basearch}" \
    --set=enabled=1 \
    --set=gpgcheck=1 \
    --set=gpgkey=https://repos.fyralabs.com/terra${releasever}/key.asc

dnf5 config-manager "${DNF_ARGS[@]}" setopt terra.excludepkgs="ghostty*"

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

dnf5 "${DNF_ARGS[@]}" config-manager addrepo \
    --id=smallstep \
    --save-filename=smallstep \
    --set=name="Smallstep" \
    --set=baseurl=https://packages.smallstep.com/stable/fedora/ \
    --set=enabled=1 \
    --set=gpgcheck=1 \
    --set=repo_gpgcheck=0 \
    --set=gpgkey=https://packages.smallstep.com/keys/smallstep-0x889B19391F774443.gpg


dnf5 config-manager "${DNF_ARGS[@]}" setopt fedora-cisco-openh264.enabled=1

for copr in "${DNF_COPRS[@]}"; do
    dnf5 "${DNF_ARGS[@]}" copr enable "$copr"
done

if ! rpm -V ffmpeg &> /dev/null ; then
    dnf5 swap "${DNF_ARGS[@]}" ffmpeg-free ffmpeg --allowerasing
fi

if yq -e '.dnf.multimedia' $CONFIG_FILE &>/dev/null ; then
    dnf5 install "${DNF_ARGS[@]}" \
        --setopt="install_weak_deps=False" \
        --exclude=PackageKit-gstreamer-plugin \
        @multimedia
fi

mkdir -p /var/opt /usr/lib/opt
if ((${#DNF_BASE[@]} || ${#DNF_COPR_PACKAGES[@]})); then
    dnf5 install "${DNF_ARGS[@]}" --allowerasing "${DNF_BASE[@]}" "${DNF_COPR_PACKAGES[@]}"
fi
for dir in /var/opt/*/; do
    [ -d "$dir" ] || continue
    name=$(basename "$dir")
    mv "$dir" "/usr/lib/opt/$name"
done

if ((${#DNF_LATEX[@]})); then
    dnf5 install "${DNF_ARGS[@]}" \
        --setopt=tsflags=nodocs \
        "${DNF_LATEX[@]}"
fi

if yq -e '.dnf.netbird' $CONFIG_FILE &>/dev/null ; then
    mkdir -p /run/systemd/system
    SYSTEMD_OFFLINE=1 dnf5 install "${DNF_ARGS[@]}" \
        netbird network-manager-netbird
    rm -rf /run/systemd/system
    rpm -q netbird network-manager-netbird

fi

if yq -e '.dnf.netbird-ui' $CONFIG_FILE &>/dev/null ; then
    mkdir -p /run/systemd/system
    SYSTEMD_OFFLINE=1 dnf5 install "${DNF_ARGS[@]}" \
        netbird-ui
    rm -rf /run/systemd/system
    rpm -q netbird-ui
fi

if ((${#DNF_FROM_URL[@]})); then
    dnf5 install "${DNF_ARGS[@]}" \
        --setopt=tsflags=nodocs \
        "${DNF_FROM_URL[@]}"
fi
