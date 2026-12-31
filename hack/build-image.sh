#!/usr/bin/env bash
# Builds the upstream KubeVirt CSI driver image from the pinned commit with
# upstream's own Dockerfile, after applying patches/*.patch in order.
#   PLATFORM=linux/arm64 hack/build-image.sh <image-ref> [extra docker buildx args...]
set -euo pipefail

ref="${1:?usage: hack/build-image.sh <image-ref> [buildx args...]}"
shift
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
commit="$(tr -d '[:space:]' <"$root/hack/upstream-commit")"
src="$(mktemp -d)"
trap 'rm -rf "$src"' EXIT
"$root/hack/patched-source.sh" "$src"

docker buildx build "$src" \
  --platform "${PLATFORM:-linux/amd64}" \
  --build-arg "git_sha=$(git -C "$src" rev-parse HEAD)" \
  --label "org.opencontainers.image.source=https://github.com/cloverworks-hq/rumpty-csi" \
  --label "org.opencontainers.image.revision=$commit" \
  --label "org.opencontainers.image.version=$("$root/hack/image-tag.sh")" \
  --label "org.opencontainers.image.licenses=Apache-2.0" \
  --label "org.opencontainers.image.title=kubevirt-csi-driver" \
  --label "org.opencontainers.image.description=KubeVirt CSI driver with a VM ownership patch" \
  --tag "$ref" \
  "$@"
