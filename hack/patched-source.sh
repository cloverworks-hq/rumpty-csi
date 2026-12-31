#!/usr/bin/env bash
# Checks out the pinned upstream commit into <dir> and applies
# patches/*.patch in order with git am.
set -euo pipefail
dir="${1:?usage: hack/patched-source.sh <empty dir>}"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
commit="$(tr -d '[:space:]' <"$root/hack/upstream-commit")"
[[ "$commit" =~ ^[0-9a-f]{40}$ ]] || { echo "hack/upstream-commit must hold a full commit SHA" >&2; exit 1; }
git -C "$dir" init -q
git -C "$dir" remote add origin https://github.com/kubevirt/csi-driver.git
git -C "$dir" fetch -q --depth 1 origin "$commit"
git -C "$dir" checkout -q --detach FETCH_HEAD
[[ "$(git -C "$dir" rev-parse HEAD)" == "$commit" ]]
shopt -s nullglob
patches=("$root"/patches/*.patch)
if ((${#patches[@]})); then
  git -C "$dir" -c user.name=rumpty-csi -c user.email=rumpty-csi@invalid am -q --committer-date-is-author-date "${patches[@]}"
fi
