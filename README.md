## Fedora Silverblue image

Todos:

- [x] MoreWaita and accent colors setup
- [x] Enable Syncthing for all users
- [x] Flatpak autoinstall at boot

## Local Testing

```
sudo podman build -t localhost/silverblue:latest -f Containerfile .
```

```
sudo image-builder build \
  --bootc-ref localhost/silverblue:latest \
  --bootc-default-fs btrfs \
  --output-dir /var/lib/libvirt/images/ \
  qcow2
```

```
sudo virt-install --name sb-test --memory 12288 --vcpus 8 \
  --import --disk path=/var/lib/libvirt/images/bootc-fedora-45-qcow2-x86_64.qcow2 \
  --os-variant fedora-unknown --boot uefi --graphics spice
```

```
sudo virsh --connect qemu:///system destroy sb-test
sudo virsh --connect qemu:///system undefine sb-test --nvram
```
