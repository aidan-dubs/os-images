#!/bin/bash
DNF_ARGS="--assumeyes --setopt=keepcache=1 --setopt=max_parallel_downloads=20"



echo -e "max_parallel_downloads=20" >> /etc/dnf/dnf.conf


dnf5 install $DNF_ARGS https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm

rpm --import https://packages.microsoft.com/keys/microsoft.asc

dnf $DNF_ARGS config-manager addrepo \
    --id=code \
    --save-filename=vscode \
    --set=name="Visual Studio Code" \
    --set=baseurl=https://packages.microsoft.com/yumrepos/vscode \
    --set=enabled=1 \
    --set=gpgcheck=1 \
    --set=gpgkey=https://packages.microsoft.com/keys/microsoft.asc

dnf $DNF_ARGS config-manager addrepo \
    --id=netbird \
    --save-filename=netbird \
    --set=name="netbird" \
    --set=baseurl=https://pkgs.netbird.io/yum/ \
    --set=enabled=1 \
    --set=gpgcheck=1 \
    --set=repo_gpgcheck=1 \
    --set=gpgkey=https://pkgs.netbird.io/yum/repodata/repomd.xml.key

dnf5 config-manager $DNF_ARGS setopt fedora-cisco-openh264.enabled=1

for copr in $DNF_COPRS; do \
        dnf5 $DNF_ARGS copr enable "$copr"; \
    done

dnf5 remove $DNF_ARGS $DNF_REMOVE

dnf5 swap $DNF_ARGS ffmpeg-free ffmpeg --allowerasing

dnf5 install $DNF_ARGS \
    --setopt="install_weak_deps=False" \
    --exclude=PackageKit-gstreamer-plugin \
    @multimedia

mkdir -p /var/opt /usr/lib/opt
mkdir -p /usr/lib/tmpfiles.d
dnf5 $DNF_ARGS install --allowerasing $DNF_BASE $DNF_COPR_PACKAGES
for dir in /var/opt/*/; do
    [ -d "$dir" ] || continue
    name=$(basename "$dir")
    mv "$dir" "/usr/lib/opt/$name"
    echo "L+ /var/opt/$name - - - - /usr/lib/opt/$name" \
        >> /usr/lib/tmpfiles.d/opt-fix.conf;
done

dnf5 install $DNF_ARGS \
    --setopt=tsflags=nodocs \
    $DNF_LATEX

dnf5 install $DNF_ARGS \
    netbird netbird-ui network-manager-netbird || true
rpm -q netbird netbird-ui network-manager-netbird

dnf5 install $dnf_args \
    --setopt=tsflags=nodocs \
    $dnf_from_url
