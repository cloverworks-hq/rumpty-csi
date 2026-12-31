# Security policy

## Supported versions

Only the latest `v0.x` release gets fixes.

## Reporting a vulnerability

Please do not open a public issue. Report it privately through
[GitHub Security Advisories](https://github.com/cloverworks-hq/rumpty-csi/security/advisories/new).
We acknowledge reports within 3 working days and aim to ship a fix for
confirmed high or critical issues within 30 days, then publish an advisory.

If the issue is in the upstream driver rather than in the
patches, charts or build here, we will help report it upstream.

## What we consider in scope

- A tenant cluster reaching, attaching, detaching, deleting or reading a
  volume or VM that does not belong to it.
- Privilege beyond what the charts grant.
- Supply-chain problems in the published images or charts.
