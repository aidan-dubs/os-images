#!/bin/bash

registry="$1"
owner="$2"
output="$3"

cat > "$output" <<'EOF'
label: "Fedora-bootc-Installer"
grub2:
  timeout: 45
  entries:
EOF

while read -r image create_user; do
    if [ "$create_user" = true ]; then
        profile=server
    else
        profile=desktop
    fi

    printf '    - name: "Install %s"\n      linux: >\n' "$image" >> "$output"
    printf '        \\${kernelpath} \\${root} inst.webui inst.profile=%s bootc.image=%s/%s/%s:latest\n' \
        "$profile" "$registry" "$owner" "$image" >> "$output"
    printf '      initrd: \\${initrdpath}\n' >> "$output"
done < "$(dirname "$output")/../images.list"
