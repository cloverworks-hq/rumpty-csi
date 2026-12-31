# rumpty-csi

Persistent volumes for RumptyCloud Kubernetes clusters.

On RumptyCloud this is installed and kept up to date for you. Full
documentation is at [rumptycloud.com/docs](https://rumptycloud.com/docs).

## Install

```sh
# Infrastructure cluster
helm upgrade --install csi-<cluster-uid> \
  oci://ghcr.io/cloverworks-hq/rumpty-csi/charts/rumpty-csi-infra --version 0.1.0 \
  --namespace <infra-namespace> \
  --set clusterUID=<cluster-uid> \
  --set 'allowedInfraStorageClasses={<infra-storage-class>}' \
  --set 'platformAPI.cidrs={<infrastructure API server>/32}'

# Tenant cluster
helm template rumpty-csi \
  oci://ghcr.io/cloverworks-hq/rumpty-csi/charts/rumpty-csi-tenant --version 0.1.0 \
  --namespace rumpty-csi \
  --set storageClass.infraStorageClassName=<infra-storage-class> | kubectl apply -f -
```

Install the infrastructure chart before the tenant chart.

## Verify

Images and charts are signed with keyless cosign:

```sh
cosign verify ghcr.io/cloverworks-hq/rumpty-csi/kubevirt-csi-driver:v0.1.0 \
  --certificate-identity-regexp '^https://github\.com/cloverworks-hq/rumpty-csi/' \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com
```

## License

Apache-2.0, see [LICENSE](LICENSE) and [NOTICE](NOTICE). Report security
issues as described in [SECURITY.md](SECURITY.md).
