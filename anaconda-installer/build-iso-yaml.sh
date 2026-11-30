#!/bin/bash
set -euo pipefail
f=/usr/lib/image-builder/bootc/iso.yaml

cat > "$f" <<EOF
label: "Fedora-bootc-Installer"
grub2:
  timeout: 5
  entries:
    - name: "Install Fedora Silverblue (bootc)"
      linux: \${kernelpath} \${root} inst.webui inst.ks=file:///usr/share/anaconda/kickstarts/base.ks
      initrd: \${initrdpath}
EOF

for VAR in $VARIANTS; do
    cat >> "$f" <<EOF
    - name: "Install Fedora ${VAR^} (bootc)"
      linux: \${kernelpath} \${root} inst.webui inst.ks=file:///usr/share/anaconda/kickstarts/${VAR}.ks
      initrd: \${initrdpath}
EOF
done
