#!/usr/bin/env bash
# Fails when the upstream commit pin, the patches and the charts disagree.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
commit="$(tr -d '[:space:]' <"$root/hack/upstream-commit")"
tag="$("$root/hack/image-tag.sh")"
status=0
for chart in "$root"/charts/*/; do
  for want in "appVersion: \"$commit\"" "rumptycloud.com/upstream-commit: $commit"; do
    grep -qF "$want" "$chart/Chart.yaml" || { echo "${chart}Chart.yaml: missing $want" >&2; status=1; }
  done
  grep -qxF "    tag: $tag" "$chart/values.yaml" || { echo "${chart}values.yaml: driver tag is not $tag (hack/image-tag.sh)" >&2; status=1; }
done
exit "$status"
