#!/bin/bash

image_ref="$(tr ' ' '\n' < /proc/cmdline | sed -n 's/^bootc.image=//p')"
mkdir -p /usr/share/anaconda
printf 'bootc --source-imgref registry:%s --target-imgref %s\n' \
    "$image_ref" "$image_ref" \
    > /usr/share/anaconda/interactive-defaults.ks
# cat >> /usr/share/anaconda/interactive-defaults.ks <<'EOF'
# %post
# if [ -d /sys/firmware/efi/efivars ] && [ -f /etc/pki/akmods/certs/akmods-ublue.der ]; then
#   mokutil --generate-hash=universalblue > /tmp/mok.hash
#   mokutil --import /etc/pki/akmods/certs/akmods-ublue.der --hash-file /tmp/mok.hash
#   rm -f /tmp/mok.hash
# fi
# %end
# EOF
