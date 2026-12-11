#!/bin/bash

plymouth-set-default-theme bgrt

KVER=$(ls /usr/lib/modules | head -n 1)

dracut --no-hostonly \
    --kver "$KVER" \
    --reproducible \
    --add "ostree plymouth" \
    --force "/usr/lib/modules/$KVER/initramfs.img"

setfattr -n user.component -v "initramfs" "/usr/lib/modules/$KVER/initramfs.img"

lsinitrd "/usr/lib/modules/$KVER/initramfs.img"
