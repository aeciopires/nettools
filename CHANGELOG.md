# Changelog

<!-- TOC -->

- [Changelog](#changelog)
- [3.3.0](#330)
- [3.2.1](#321)
- [3.2.0](#320)
- [3.1.0](#310)
- [3.0.0](#300)
- [2.2.0](#220)
- [2.1.0](#210)
- [2.0.0](#200)
- [1.0.0](#100)

<!-- TOC -->

# 3.3.0

Date: 10/12/2026

> This image supports the linux/amd64, linux/arm/v6, linux/arm/v7, and linux/arm64 processor architectures

- **Base image**: ``alpine`` 3.24.4 -> 3.25.0
- **Release process**: the new ``scripts/version.sh`` validates the ``VERSION`` file (a missing or invalid file stops ``make``) and adds ``make version``, ``make set-version NEW_VERSION=X.Y.Z`` and ``make check-version``. ``make release`` and the publish workflow fail if ``nettools.yaml``, ``README.md`` or this changelog disagree with ``VERSION``, and the workflow also fails if the pushed tag differs from ``VERSION``
- **Packages**: rebuilt with the latest packages of the edge repositories (``actions/checkout``, the ``docker/*`` actions, ``sigstore/cosign-installer`` and the kind node image ``kindest/node:v1.37.0`` were already on the latest versions)
- Result of vulnerability scan with aquasec/trivy (0.77.0, local ``linux/amd64`` build):

```
Trivy Report Summary

┌───────────────────────────────────────────┬────────┬─────────────────┐
│                  Target                   │  Type  │ Vulnerabilities │
├───────────────────────────────────────────┼────────┼─────────────────┤
│ aeciopires/nettools:3.3.0 (alpine 3.25.0) │ alpine │        0        │
└───────────────────────────────────────────┴────────┴─────────────────┘
Legend:
- '-': Not scanned
- '0': Clean (no security findings detected)
```

# 3.2.1

Date: 30/11/2026

> This image supports the linux/amd64, linux/arm/v6, linux/arm/v7, and linux/arm64 processor architectures

- **GitHub Actions**: bump ``sigstore/cosign-installer`` from v4.1.3 to v4.1.4 and cosign from v3.1.4 to v3.1.6
- **Packages**: rebuilt with the latest packages of the edge repositories (``alpine`` 3.24.4, ``actions/checkout``, the ``docker/*`` actions and the kind node image ``kindest/node:v1.37.0`` were already on the latest versions)
- Result of vulnerability scan with aquasec/trivy:

```
Trivy Report Summary

┌───────────────────────────────────────────┬────────┬─────────────────┬─────────┐
│                  Target                   │  Type  │ Vulnerabilities │ Secrets │
├───────────────────────────────────────────┼────────┼─────────────────┼─────────┤
│ aeciopires/nettools:3.2.1 (alpine 3.24.4) │ alpine │        0        │    -    │
└───────────────────────────────────────────┴────────┴─────────────────┴─────────┘
Legend:
- '-': Not scanned
- '0': Clean (no security findings detected)
```

# 3.2.0

Date: 08/11/2026

> This image supports the linux/amd64, linux/arm/v6, linux/arm/v7, and linux/arm64 processor architectures

- **alpine**: bump version from 3.24.1 to 3.24.4
- **Dockerfile**: run ``apk upgrade`` on the stable repositories before enabling edge (fixes CVE-2026-4738 in zlib) and upgrade ``musl``/``musl-utils`` from edge (fixes CVE-2026-107891), keeping ``alpine-base`` on the stable release
- **GitHub Actions**: bump ``actions/checkout`` to v7.0.1, ``sigstore/cosign-installer`` to v4.1.3 (cosign v3.1.4), ``docker/setup-qemu-action`` to v4.4.0, ``docker/setup-buildx-action`` to v4.4.1, ``docker/login-action`` to v4.8.0, ``docker/metadata-action`` to v6.2.0 and ``docker/build-push-action`` to v7.4.0
- **Makefile**: added ``kind-create``, ``kind-load``, ``deploy``, ``undeploy`` and ``kind-delete`` targets to validate the image in a local kind cluster (1 control-plane + 2 workers, Kubernetes v1.37) defined in ``kind-config.yaml``
- **README.md**: added the missing ``mlocate`` package to the tool list and documented the kind workflow
- Result of vulnerability scan with aquasec/trivy:

```
Trivy Report Summary

┌───────────────────────────────────────────┬────────┬─────────────────┬─────────┐
│                  Target                   │  Type  │ Vulnerabilities │ Secrets │
├───────────────────────────────────────────┼────────┼─────────────────┼─────────┤
│ aeciopires/nettools:3.2.0 (alpine 3.24.4) │ alpine │        0        │    -    │
└───────────────────────────────────────────┴────────┴─────────────────┴─────────┘
Legend:
- '-': Not scanned
- '0': Clean (no security findings detected)
```

# 3.1.0

Date: 12/07/2026

> This image supports the linux/amd64, linux/arm/v6, linux/arm/v7, and linux/arm64 processor architectures

- **alpine**: bump version from 3.22.2 to 3.24.1
- Result of vulnerability scan with aquasec/trivy:

```
Trivy Report Summary

┌───────────────────────────────────────────┬────────┬─────────────────┬─────────┐
│                  Target                   │  Type  │ Vulnerabilities │ Secrets │
├───────────────────────────────────────────┼────────┼─────────────────┼─────────┤
│ aeciopires/nettools:3.1.0 (alpine 3.24.1) │ alpine │        0        │    -    │
└───────────────────────────────────────────┴────────┴─────────────────┴─────────┘
Legend:
- '-': Not scanned
- '0': Clean (no security findings detected)
```

# 3.0.0

Date: 11/12/2025

> This image supports the linux/amd64, linux/arm/v6, linux/arm/v7, and linux/arm64 processor architectures

- Added the follow packages:
  - apache2-utils
  - bind-tools
  - bird
  - bridge-utils
  - busybox-extras
  - dhcping
  - file
  - fping
  - gnupg
  - httpie
  - iftop
  - iperf
  - ipset
  - iptraf-ng
  - iputils-tracepath
  - ipvsadm
  - jq
  - lz4
  - net-snmp-tools
  - ngrep
  - nmap-nping
  - nmap-scripts
  - oh-my-zsh
  - openssl
  - openssh
  - scapy
  - speedtest-cli
  - strace
  - swaks
  - tcptraceroute
  - tripp
  - websocat
  - zstd
  - zsh
- Result of vulnerability scan with aquasec/trivy:

```
Report Summary

┌───────────────────────────────────────────┬────────┬─────────────────┬─────────┐
│                  Target                   │  Type  │ Vulnerabilities │ Secrets │
├───────────────────────────────────────────┼────────┼─────────────────┼─────────┤
│ aeciopires/nettools:3.0.0 (alpine 3.22.2) │ alpine │        0        │    -    │
└───────────────────────────────────────────┴────────┴─────────────────┴─────────┘
Legend:
- '-': Not scanned
- '0': Clean (no security findings detected)
```

# 2.2.0

Date: 10/28/2025

> This image supports the linux/amd64, linux/arm/v6, linux/arm/v7, and linux/arm64 processor architectures

- **alpine**: bump version from 3.21.3 to 3.22.2
- Result of vulnerability scan with aquasec/trivy:

```
Trivy Report Summary

┌───────────────────────────────────────────┬────────┬─────────────────┬─────────┐
│                  Target                   │  Type  │ Vulnerabilities │ Secrets │
├───────────────────────────────────────────┼────────┼─────────────────┼─────────┤
│ aeciopires/nettools:2.2.0 (alpine 3.22.2) │ alpine │        0        │    -    │
└───────────────────────────────────────────┴────────┴─────────────────┴─────────┘
Legend:
- '-': Not scanned
- '0': Clean (no security findings detected)
```

# 2.1.0

Date: 03/19/2025

> This image supports the linux/amd64, linux/arm/v6, linux/arm/v7, and linux/arm64 processor architectures

- **alpine**: 3.21.3
- Result of vulnerability scan with aquasec/trivy:

```
Trivy Report Summary

┌───────────────────────────────────────────┬────────┬─────────────────┬─────────┐
│                  Target                   │  Type  │ Vulnerabilities │ Secrets │
├───────────────────────────────────────────┼────────┼─────────────────┼─────────┤
│ aeciopires/nettools:2.1.0 (alpine 3.21.3) │ alpine │        0        │    -    │
└───────────────────────────────────────────┴────────┴─────────────────┴─────────┘
Legend:
- '-': Not scanned
- '0': Clean (no security findings detected)
```

# 2.0.0

Date: 12/04/2024

> This image supports the linux/amd64, linux/arm/v6, linux/arm/v7, and linux/arm64 processor architectures

- **alpine**: 3.20.3
- Result of vulnerability scan with aquasec/trivy:

```
nettools:2.0.0 (alpine 3.20.3)
==============================
Total: 2 (UNKNOWN: 0, LOW: 2, MEDIUM: 0, HIGH: 0, CRITICAL: 0)

┌────────────┬───────────────┬──────────┬────────┬───────────────────┬───────────────┬───────────────────────────────────────────────────────────┐
│  Library   │ Vulnerability │ Severity │ Status │ Installed Version │ Fixed Version │                           Title                           │
├────────────┼───────────────┼──────────┼────────┼───────────────────┼───────────────┼───────────────────────────────────────────────────────────┤
│ libcrypto3 │ CVE-2024-9143 │ LOW      │ fixed  │ 3.3.2-r0          │ 3.3.2-r1      │ openssl: Low-level invalid GF(2^m) parameters lead to OOB │
│            │               │          │        │                   │               │ memory access                                             │
│            │               │          │        │                   │               │ https://avd.aquasec.com/nvd/cve-2024-9143                 │
├────────────┤               │          │        │                   │               │                                                           │
│ libssl3    │               │          │        │                   │               │                                                           │
│            │               │          │        │                   │               │                                                           │
│            │               │          │        │                   │               │                                                           │
└────────────┴───────────────┴──────────┴────────┴───────────────────┴───────────────┴───────────────────────────────────────────────────────────┘
```

# 1.0.0

Date: 11/20/2023

> This image supports the linux/amd64, linux/arm/v6, linux/arm/v7, and linux/arm64 processor architectures

- Initial version.
- **alpine**: 3.18.4
- Result of vulnerability scan with aquasec/trivy:

```
nettools:1.0.0 (alpine 3.18.4)
==============================
Total: 0 (UNKNOWN: 0, LOW: 0, MEDIUM: 0, HIGH: 0, CRITICAL: 0)
```
