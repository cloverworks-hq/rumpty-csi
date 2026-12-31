# Changelog

All notable changes are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project
uses [Semantic Versioning](https://semver.org/).

## [0.1.0] - 2026-12-31

First release.

### Added

- Driver image built from the upstream open-source CSI driver with three
  patches:
  - `--require-vm-labels`: attach and detach only when the target VM and
    the DataVolume carry the tenant cluster's labels, refusing and logging
    otherwise; detach from the orphaned VMI of a deleted VM still works.
  - The node plugin waits for the block device to reach the requested size
    before growing the filesystem, so online expansion cannot finish early.
  - The runtime base image is pinned by digest.
- `rumpty-csi-infra` chart: controller with a namespaced Role, egress
  NetworkPolicy, infrastructure StorageClass allow list, and no
  infrastructure token in the sidecars.
- `rumpty-csi-tenant` chart: CSIDriver, node DaemonSet and the default
  `rumpty-ssd` StorageClass (`WaitForFirstConsumer`, expandable).
- CI: lint, chart unit tests, patch unit tests, image build and scan, kind
  smoke test; images and charts published to GHCR with SBOM, provenance and
  keyless cosign signatures.

### Known limitations

- No snapshots, clones, ReadWriteMany, `readOnly` or `mountOptions`.
- The image is not distroless: the node plugin needs `mkfs`, `resize2fs`
  and `udev` from the base image. The controller runs as non-root; the node
  plugin must run privileged.
- Builds are pinned but not bit-for-bit reproducible: upstream's build
  embeds the build date and installs base packages with `dnf`.

### Upgrade notes

First release; nothing to migrate. From here on, upgrade the charts and
the image together: the charts pass `--require-vm-labels`, which an
unpatched image does not know.

[0.1.0]: https://github.com/cloverworks-hq/rumpty-csi/releases/tag/v0.1.0
