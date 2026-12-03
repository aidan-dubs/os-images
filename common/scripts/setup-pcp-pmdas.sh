#!/bin/bash

set -eu

for pmda in libvirt lmsensors mounts podman smart sockets systemd btrfs xfs; do
    touch "/var/lib/pcp/pmdas/$pmda/.NeedInstall"
done

mkdir -p /usr/lib/pcp/config/pmda /usr/lib/pcp
mv /var/lib/pcp/pmdas /usr/lib/pcp/pmdas
mv /var/lib/pcp/pmns /usr/lib/pcp/pmns

for file in /var/lib/pcp/config/pmda/*; do
    [ -f "$file" ] || continue
    mv "$file" "/usr/lib/pcp/config/pmda/${file##*/}"
done

rm -f /var/lib/grafana/grafana.db


mkdir -p /usr/lib/grafana
mv /var/lib/grafana/plugins /usr/lib/grafana/plugins
