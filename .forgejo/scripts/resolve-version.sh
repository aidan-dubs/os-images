#!/usr/bin/env bash
set -euo pipefail

source_image=${1:?source image reference required}
registry_repo=${2:?registry repository required}
base_version_file=${3:-}

source_version=$(buildah inspect --format \
    '{{index .OCIv1.Config.Labels "org.opencontainers.image.version"}}' \
    "$source_image")
if [[ -n $base_version_file && -s $base_version_file ]]; then
    base_version=$(<"$base_version_file")
else
    base_version=$source_version
    if [[ -n $base_version_file ]]; then
        printf '%s\n' "$base_version" > "$base_version_file"
    fi
fi

if [[ $base_version =~ ^([0-9]+)\.([0-9]{8})\.([0-9]+)$ ]]; then
    version_prefix="${BASH_REMATCH[1]}.${BASH_REMATCH[2]}"
    max_index=$((10#${BASH_REMATCH[3]}))
else
    echo "Unsupported base OCI version: $base_version" >&2
    exit 1
fi

if tags_json=$(skopeo list-tags "docker://$registry_repo" 2>/dev/null); then
    existing_indexes=$(
        jq -r --arg prefix "$version_prefix." '
            .Tags[]?
            | select(startswith($prefix))
            | ltrimstr($prefix)
            | select(test("^[0-9]+$"))
        ' <<< "$tags_json"
    )
    while IFS= read -r index; do
        [[ $index =~ ^[0-9]+$ ]] || continue
        index=$((10#$index))
        if (( index > max_index )); then
            max_index=$index
        fi
    done <<< "$existing_indexes"
fi

printf '%s.%s\n' "$version_prefix" "$((max_index + 1))"
