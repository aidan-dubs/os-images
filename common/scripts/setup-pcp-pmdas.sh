#!/bin/bash

set -eu

export SYSTEMD_OFFLINE=1
export PCPQA_SYSTEMD=no

ip link set lo up

mkdir -p /var/log/pcp/pmcd
chown -R pcp:pcp /var/log/pcp
systemctl enable pmcd.service
/usr/libexec/pcp/lib/pmcd start
trap '/usr/libexec/pcp/lib/pmcd stop' EXIT

for pmda in libvirt lmsensors mounts podman smart sockets systemd; do
    (cd "/var/lib/pcp/pmdas/$pmda" && ./Install -Q)
done

/usr/libexec/pcp/lib/pmcd stop
trap - EXIT

mkdir -p /usr/lib/pcp/config/pmda /usr/lib/pcp /usr/lib/tmpfiles.d
mv /var/lib/pcp/pmdas /usr/lib/pcp/pmdas
mv /var/lib/pcp/pmns /usr/lib/pcp/pmns

{
    printf '%s\n' \
        'd /var/lib/pcp 0755 pcp pcp -' \
        'd /var/lib/pcp/config 0755 pcp pcp -' \
        'd /var/lib/pcp/config/pmda 0755 pcp pcp -' \
        'L+ /var/lib/pcp/pmdas - - - - /usr/lib/pcp/pmdas' \
        'L+ /var/lib/pcp/pmns - - - - /usr/lib/pcp/pmns'
    for file in /var/lib/pcp/config/pmda/*; do
        [ -f "$file" ] || continue
        name=${file##*/}
        mv "$file" "/usr/lib/pcp/config/pmda/$name"
        printf 'C /var/lib/pcp/config/pmda/%s - - - - /usr/lib/pcp/config/pmda/%s\n' \
            "$name" "$name"
    done
} > /usr/lib/tmpfiles.d/zz-pcp-image.conf

rm -f /var/lib/grafana/grafana.db
