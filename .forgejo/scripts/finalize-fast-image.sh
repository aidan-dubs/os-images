#!/usr/bin/env bash
set -euo pipefail

source_image=${1:?source image reference required}
output_image=${2:?output image reference required}
version=${3:?OCI version required}
version_tag=${4:?versioned image reference required}

container=$(buildah from --pull=never "$source_image")
trap 'buildah rm "$container" >/dev/null || true' EXIT

buildah config \
    --unsetlabel ostree.commit \
    --unsetlabel ostree.final-diffid \
    --label containers.bootc=1 \
    --label ostree.bootable=true \
    --label "org.opencontainers.image.version=$version" \
    "$container"
buildah commit --identity-label=false "$container" "$output_image"
buildah tag "$output_image" "$version_tag"
