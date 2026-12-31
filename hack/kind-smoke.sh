#!/usr/bin/env bash
# shellcheck disable=SC2317,SC2329 # helpers are called through check and trap
# Installs both charts into one kind cluster, which plays both the platform
# and the tenant cluster. It proves the pods start under their security
# settings, the node plugin registers, the sidecars win leader election
# with the tenant RBAC, and the platform RBAC is namespaced. It does not
# provision volumes: that needs KubeVirt and CDI.
#   hack/kind-smoke.sh <driver-image-ref>
set -euo pipefail

image="${1:?usage: hack/kind-smoke.sh <driver-image-ref>}"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
infra_ns=infra-ci
tenant_ns=rumpty-csi
uid=01a2c9ab-0000-7000-8000-00000000c1c1
sa="csi-${uid}"
repo="${image%:*}"
tag="${image##*:}"
ctx="$(kubectl config current-context)"
[[ "$ctx" == kind-* ]] || { echo "refusing to run against context '$ctx': kind clusters only" >&2; exit 2; }
work="$(mktemp -d)"
cleanup() { rm -rf "$work"; }
dump() {
  kubectl get pods -A -o wide || true
  kubectl -n "$tenant_ns" describe pods || true
  kubectl -n "$infra_ns" describe pods || true
  kubectl -n "$tenant_ns" logs ds/rumpty-csi-node --all-containers --tail=100 || true
  kubectl -n "$infra_ns" logs deploy/"$sa" --all-containers --tail=100 || true
  kubectl get events -A --sort-by=.lastTimestamp | tail -50 || true
}
trap cleanup EXIT
trap dump ERR

node="$(kubectl get nodes -o jsonpath='{.items[0].metadata.name}')"
kubectl annotate node "$node" --overwrite \
  csi.kubevirt.io/infra-vm-name=vm-ci csi.kubevirt.io/infra-vm-namespace="$infra_ns"

kubectl create namespace "$infra_ns"
kubectl create namespace "$tenant_ns"
kubectl label namespace "$tenant_ns" pod-security.kubernetes.io/enforce=privileged
helm install rumpty-csi "$root/charts/rumpty-csi-tenant" --namespace "$tenant_ns" \
  --set namespace.create=false \
  --set storageClass.infraStorageClassName=infra-ci-class \
  --set image.driver.repository="$repo" --set image.driver.tag="$tag" \
  --set controllerIdentity.kind=ServiceAccount \
  --set controllerIdentity.name=tenant-identity \
  --set controllerIdentity.namespace="$tenant_ns" \
  --wait --timeout 5m
kubectl -n "$tenant_ns" create serviceaccount tenant-identity

kubectl config view --minify --raw -o jsonpath='{.clusters[0].cluster.certificate-authority-data}' | base64 -d >"$work/ca.crt"
kubectl -n "$tenant_ns" create token tenant-identity --duration=1h >"$work/token"
kubectl config --kubeconfig "$work/kubeconfig" set-cluster tenant \
  --server "https://kubernetes.default.svc" --certificate-authority "$work/ca.crt" --embed-certs
printf 'users:\n- name: csi\n  user:\n    token: %s\n' "$(<"$work/token")" >"$work/user.yaml"
kubectl config --kubeconfig "$work/kubeconfig" set-context tenant --cluster tenant --user csi
kubectl config --kubeconfig "$work/kubeconfig" use-context tenant
KUBECONFIG="$work/kubeconfig:$work/user.yaml" kubectl config view --flatten >"$work/merged"
mv "$work/merged" "$work/kubeconfig"
kubectl -n "$infra_ns" create secret generic "${sa}-tenant-kubeconfig" --from-file=kubeconfig="$work/kubeconfig"

helm install csi "$root/charts/rumpty-csi-infra" --namespace "$infra_ns" \
  --set clusterUID="$uid" \
  --set 'allowedInfraStorageClasses={infra-ci-class}' \
  --set networkPolicy.enabled=false \
  --set image.driver.repository="$repo" --set image.driver.tag="$tag" \
  --wait --timeout 5m

fail=0
check() { if "$@"; then echo "PASS $*"; else echo "FAIL $*"; fail=1; fi; }
csinode_registered() {
  kubectl get csinode "$node" -o jsonpath='{.spec.drivers[*].name}' | grep -qw csi.kubevirt.io
}
node_id_is_vm() {
  [[ "$(kubectl get csinode "$node" -o jsonpath='{.spec.drivers[?(@.name=="csi.kubevirt.io")].nodeID}')" == "$infra_ns/vm-ci" ]]
}
leases_held() {
  local holders
  holders="$(kubectl -n "$tenant_ns" get leases -o jsonpath='{range .items[*]}{.spec.holderIdentity}{"\n"}{end}' | grep -c . || true)"
  ((holders >= 3))
}
# Asks the API server directly, so CRDs need not be installed in kind.
#   sar <verb> <group> <resource> [subresource] [namespace]
sar() {
  kubectl create -o jsonpath='{.status.allowed}' -f - 2>/dev/null <<EOF || true
apiVersion: authorization.k8s.io/v1
kind: SubjectAccessReview
spec:
  user: system:serviceaccount:${infra_ns}:${sa}
  groups: [system:serviceaccounts, "system:serviceaccounts:${infra_ns}", system:authenticated]
  resourceAttributes: {verb: "$1", group: "$2", resource: "$3", subresource: "${4:-}", namespace: "${5:-}"}
EOF
}
can() { [[ "$(sar "$@")" == true ]]; }
cannot() { [[ "$(sar "$@")" == false ]]; }

for _ in $(seq 1 30); do leases_held && break; sleep 5; done
check csinode_registered
check node_id_is_vm
check leases_held
check can create cdi.kubevirt.io datavolumes "" "$infra_ns"
check can update subresources.kubevirt.io virtualmachines addvolume "$infra_ns"
check can update subresources.kubevirt.io virtualmachines removevolume "$infra_ns"
check cannot update subresources.kubevirt.io virtualmachines addvolume default
check cannot create cdi.kubevirt.io datavolumes "" default
check cannot get "" secrets "" "$infra_ns"
check cannot list "" persistentvolumes
check cannot list "" nodes

if ((fail)); then dump; fi
exit "$fail"
