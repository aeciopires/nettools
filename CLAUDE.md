# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository purpose

This repo builds and publishes `aeciopires/nettools`, a small multi-arch Alpine-based Docker image bundling networking/troubleshooting CLI tools (tcpdump, nmap, mtr, iproute2, trippy, etc.) plus a zsh/oh-my-zsh environment with a custom MOTD. There is no application source code — this is purely Docker packaging, documentation, and release automation. Do not propose adding runtime/application logic; changes should stay scoped to the Dockerfile, build tooling, Kubernetes manifest, and docs.

## Repository layout

- `Dockerfile` — single-stage build FROM `alpine` (edge repos enabled for main/testing/community). It runs `apk upgrade` *before* adding the edge repos (so `alpine-base` stays on the stable release — upgrading after enabling edge turns `/etc/alpine-release` into an edge alpha) and only upgrades specific packages from edge when a CVE fix exists only there (currently `musl`/`musl-utils`). Then it installs the tool list via `apk add`, installs oh-my-zsh + zsh plugins (autosuggestions, syntax-highlighting), copies `files/zshrc` and `files/99-motd.sh`, and wires up MOTD for bash/ash/profile shells. Container entrypoint just loops (`sleep 30`) so it stays alive for `exec`/`kubectl exec` use.
- `files/zshrc` — the container's `.zshrc`, defines oh-my-zsh plugins (git, kubectl, kubectx, k9s, helm, docker, etc.) and shows the MOTD on shell start.
- `files/99-motd.sh` — generates `/etc/motd` with an ASCII banner and live container/node info (hostname, kernel, CPU, memory, disk, network addresses).
- `VERSION` — plain-text file holding the current image version (e.g. `3.1.0`); this is the single source of truth for the image tag.
- `Makefile` — all build/release automation (see Commands below). Reads `VERSION` from the `VERSION` file via `scripts/version.sh get` (make stops if the file is missing or not `X.Y.Z`).
- `scripts/version.sh` — `get`, `set X.Y.Z` (writes `VERSION` and the image tag in `nettools.yaml`/`README.md`) and `check` (fails if those files or the `CHANGELOG.md` section disagree with `VERSION`). Bash 3.2/BSD sed compatible. Used by `make version`, `make set-version NEW_VERSION=X.Y.Z`, `make check-version` (run by `make release`) and by the publish workflow, which also fails if the pushed tag differs from `VERSION`.
- `nettools.yaml` — example Kubernetes Deployment manifest for running the image in-cluster (sleep-forever pod, `NET_RAW` capability added for tools like ping/tcpdump).
- `kind-config.yaml` — local kind cluster definition (name `nettools`, context `kind-nettools`; 1 control-plane + 2 workers pinned to a `kindest/node:v1.37.x@sha256:...` image). Bump the node image when moving to a newer Kubernetes/kind release.
- `README.md` — usage instructions (`docker run`, `kubectl run`, manifest apply) and the authoritative tool list; keep in sync with `Dockerfile`'s `apk add` list when tools change.
- `CHANGELOG.md` — per-version notes including the Trivy vulnerability scan summary; append an entry for every version bump.
- `CONTRIBUTING.md` / `REQUIREMENTS.md` — fork/branch/PR workflow and local dev prerequisites (Docker, make, Trivy).
- `.github/workflows/docker-publish.yml` — CI: on push of a `v*.*.*` tag, builds and pushes multi-arch images (amd64, arm64, arm/v7, arm/v6) via `docker buildx`/QEMU, tagging `:MAJOR`, `:MAJOR.MINOR`, `:MAJOR.MINOR.PATCH`, and `:latest`.

## Commands

All commands are run from the repo root via `make`. `make help` (the default goal, so plain `make` too) lists every target and overridable variable, read from the `## Description` comments of the Makefile: when adding a target, put `## Description` on its line (`##@ Name` starts a section); for an overridable variable, put `## Description` on the line above `VAR ?= value` (a comment on the same line adds spaces to the value). `make requirements` (checks `docker` and `git` are installed) runs automatically from the other targets.

- `make image` — builds and pushes the multi-arch image using `docker buildx` for both `${VERSION}` and `latest` tags, then runs a local Trivy scan against the freshly built `${VERSION}` tag. Prompts interactively for Docker Hub username/password and logs in. Use this for manual/local builds.
- `make release` — the official release path: verifies the working tree is clean and `v${VERSION}` doesn't already exist, then creates and pushes the git tag `v${VERSION}` (read from the `VERSION` file). Pushing that tag is what triggers `.github/workflows/docker-publish.yml` to build, scan, and publish the multi-arch image to Docker Hub.
- `make container` — runs the published image locally (`docker run -it --rm`, prompts for Docker Hub username to build the image reference).
- `make logs` — tails logs of the running `nettools` container.
- `make down` — force-removes the running `nettools` container.
- `make kind-create` / `make kind-delete` — create (idempotent) / delete the local kind cluster from `kind-config.yaml`.
- `make kind-load` — loads the locally built image referenced in `nettools.yaml` into the kind nodes (needed to test a version not yet on Docker Hub; build it first with `docker build -t aeciopires/nettools:$(cat VERSION) .`).
- `make deploy` / `make undeploy` — apply / delete `nettools.yaml` in the kind cluster (`NAMESPACE=...` overrides `default`); `deploy` waits for the rollout.

There is no test suite, linter, or build step beyond the Docker image build itself; validation is: build the image, smoke-test the tools inside it, run a Trivy scan (`aquasec/trivy image <name>:<tag>`, see `REQUIREMENTS.md`), and optionally validate the Deployment in kind (`make kind-create kind-load deploy`). Also check `cat /etc/alpine-release` in the built image matches the `FROM` tag.

Packages are unpinned and come from edge, so they float to the latest on each build; "updating versions" means bumping the `FROM alpine:` tag, the GitHub Actions versions in the workflow, and the kind node image.

## Release process

1. Add/remove packages in the `Dockerfile`'s `apk add` list, and mirror the change in the tool list in `README.md`.
2. Run `make set-version NEW_VERSION=X.Y.Z` (writes the `VERSION` file and the image tag references in `README.md` and `nettools.yaml`).
3. Add a new entry at the top of `CHANGELOG.md` (date + what changed + Trivy scan summary once available), keeping its TOC list updated.
4. Run `make check-version` (`make release` also runs it).
5. Commit the changes, then run `make release` (or manually `git tag vMAJOR.MINOR.PATCH && git push origin vMAJOR.MINOR.PATCH`) — pushing that tag is what triggers `.github/workflows/docker-publish.yml` to build, push, and tag the multi-arch image on Docker Hub.

The `release-chart` skill does not apply here (that's for a different, Helm-chart repo); there is no dedicated release skill for this repo — follow the manual steps above.
