#!/usr/bin/env bash
# Prints the driver image tag: <upstream commit>-p<first 12 hex of the
# sha256 over patches/*.patch in order>. A change to any patch gives a new
# tag, so a patch fix is always published.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
commit="$(tr -d '[:space:]' <"$root/hack/upstream-commit")"
shopt -s nullglob
patches=("$root"/patches/*.patch)
((${#patches[@]})) || { echo "$commit"; exit 0; }
sum="$(cat "${patches[@]}" | { sha256sum 2>/dev/null || shasum -a 256; } | cut -c1-12)"
echo "${commit}-p${sum}"
