#!/bin/bash
set -euo pipefail

CONFIG_FILE=${1:?Usage: gnome-extensions.sh CONFIG_FILE}
if [[ ! -r "$CONFIG_FILE" ]]; then
    echo "Cannot read config file: $CONFIG_FILE" >&2
    exit 1
fi

GNOME_EXTENSIONS=$(yq -r '.gnome.extensions[]' "$CONFIG_FILE")
mapfile -t GNOME_EXTENSION_LIST <<< "$GNOME_EXTENSIONS"

SHELL_VER=$(gnome-shell --version | grep -oP '\d+' | head -1)
echo "GNOME Shell major version: ${SHELL_VER}"

for UUID in "${GNOME_EXTENSION_LIST[@]}"; do
    case "$UUID" in
        *gcampax*) continue ;;
    esac

    if ! DL=$(curl -fsSL -G "https://extensions.gnome.org/extension-info/" --data-urlencode "uuid=${UUID}" --data-urlencode "shell_version=${SHELL_VER}" | python3 -c 'import sys,json; print(json.load(sys.stdin)["download_url"])') || [ -z "$DL" ]; then

        echo "WARNING: no compatible build of ${UUID} for Shell ${SHELL_VER}, skipping" >&2
        continue
    fi
    DEST="/usr/share/gnome-shell/extensions/${UUID}"
    mkdir -p "$DEST"
    curl -fsSL "https://extensions.gnome.org${DL}" -o /tmp/ext.zip
    unzip -q -o /tmp/ext.zip -d "$DEST"
    rm /tmp/ext.zip

    if [ -d "$DEST/schemas" ]; then
        glib-compile-schemas "$DEST/schemas"
    fi
done

test -f /usr/share/gnome-shell/extensions/auto-adwaita-colors@celiopy/metadata.json
chmod -R u=rwX,go=rX /usr/share/gnome-shell/extensions/

# Enable them by default for all users
mkdir -p /etc/dconf/db/local.d
LIST=$(printf "'%s'," "${GNOME_EXTENSION_LIST[@]}" | sed 's/,$//')
printf "[org/gnome/shell]\nenabled-extensions=[%s]\n" "$LIST" > /etc/dconf/db/local.d/00-extensions
dconf update
