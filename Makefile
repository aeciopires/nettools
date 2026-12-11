#---------------------------
#---------------------------
# VARIABLES
#---------------------------
#---------------------------

# Version is read from the VERSION file (single source of truth) and validated by
# scripts/version.sh: a missing or invalid file stops make.
# To release a new version, run `make set-version NEW_VERSION=X.Y.Z`, update the
# CHANGELOG.md, commit and run `make release`.
VERSION := $(shell scripts/version.sh get)
ifeq ($(strip $(VERSION)),)
$(error Invalid or missing VERSION file. See scripts/version.sh)
endif

PATH_DOCKERFILE="./Dockerfile"

# Only Ubuntu
SHELL=/usr/bin/bash
# Only MacOS using brew
#SHELL=/opt/homebrew/bin/bash

# Change the value as needed
APP_NAME="nettools"

# Kind cluster (local validation). The cluster name is defined in the config file.
KIND_CONFIG="./kind-config.yaml"
KIND_CLUSTER_NAME="nettools"
KUBE_CONTEXT="kind-nettools"
PATH_MANIFEST="./nettools.yaml"
## Namespace used by deploy/undeploy (e.g. make deploy NAMESPACE=my-namespace)
NAMESPACE ?= default

# Platforms supported. Reference: https://docs.docker.com/build/building/multi-platform/
SUPPORTED_PLATFORMS="linux/amd64,linux/arm/v6,linux/arm/v7,linux/arm64"

# Refereces about the docker buildx:
# https://docs.docker.com/build/building/multi-platform/
# https://docs.docker.com/reference/cli/docker/buildx/build
# https://unix.stackexchange.com/questions/748633/error-multiple-platforms-feature-is-currently-not-supported-for-docker-driver
# https://collabnix.com/error-multiple-platforms-feature-is-currently-not-supported-for-docker-driver/
# https://gist.github.com/brianjbayer/d80f60fc6084e77e049f0bb442449519
# https://medium.com/@delphinenyaboke/error-multi-platform-build-is-not-supported-for-the-docker-driver-8883a7a26472
# https://stackoverflow.com/questions/64403659/docker-buildx-image-not-showing-in-docker-image-ls

REQUIRED_PACKAGES := docker git

# "make" without a target shows the help.
.DEFAULT_GOAL := help

# Every recipe runs in a single shell (multi-line if/read blocks).
.ONESHELL:

.PHONY: help requirements version set-version check-version release image container logs down kind-create kind-delete kind-load deploy undeploy

#----------------------------------------------------------------------------------------------------------





#---------------------------
#---------------------------
# MAIN
#---------------------------
#---------------------------

# References
# https://ryanstutorials.net/bash-scripting-tutorial/bash-input.php
# https://stackoverflow.com/questions/3743793/makefile-why-is-the-read-command-not-reading-the-user-input
# https://stackoverflow.com/questions/60147129/interactive-input-of-a-makefile-variable
# https://makefiletutorial.com/
# https://stackoverflow.com/questions/589276/how-can-i-use-bash-syntax-in-makefile-targets
# https://til.hashrocket.com/posts/k3kjqxtppx-escape-dollar-sign-on-makefiles
# https://stackoverflow.com/questions/5618615/check-if-a-program-exists-from-a-makefile

# Self-documented help. To show a new target in the help, add a comment
# starting with "##" on the line of the target ("target: ## Description").
# "##@ Name" starts a new section. Variables that can be overridden from the
# command line are documented with a "## Description" line just above the
# "VAR ?= value" line (a comment on the same line would add spaces to the value).
##@ General

help: ## Show this help
	@awk 'BEGIN { FS = ":.*## " } \
		/^##@/ { printf "\n\033[1m%s\033[0m\n", substr($$0, 5); next } \
		/^[a-zA-Z0-9_.-]+:.*## / { printf "  \033[36m%-14s\033[0m %s\n", $$1, $$2 }' $(MAKEFILE_LIST)
	@printf "\n\033[1mVariables (override with make TARGET VAR=value)\033[0m\n"
	@awk '/^## / { desc = substr($$0, 4); next } \
		/^[A-Z_]+ *[?]=/ && desc != "" { split($$0, kv, / *[?]= */); \
			printf "  \033[36m%-14s\033[0m %s (default: %s)\n", kv[1], desc, kv[2] } \
		{ desc = "" }' $(MAKEFILE_LIST)
	@printf "\nUsage: make \033[36mTARGET\033[0m [VAR=value]\nVersion (VERSION file): %s\n" ${VERSION}

requirements: ## Check that the required packages (docker, git) are installed
	@for package in ${REQUIRED_PACKAGES}; do
		command -v "$$package" >/dev/null 2>&1 || { echo "[ERROR] Please install '$$package'"; exit 1; }
		echo "[INFO] Found '$$package'"
	done

# Tags the commit with the version from the VERSION file and pushes the tag,
# which triggers .github/workflows/docker-publish.yml to build, scan and
# publish the multi-arch image to Docker Hub.
##@ Version (single source of truth: the VERSION file)

version: ## Print the image version (VERSION file)
	@echo "${VERSION}"

## New image version for set-version (X.Y.Z, without the "v" prefix)
NEW_VERSION ?=

set-version: ## Write NEW_VERSION in VERSION and in the image tag of nettools.yaml and README.md
	@test -n "${NEW_VERSION}" || { echo "[ERROR] Usage: make set-version NEW_VERSION=X.Y.Z"; exit 1; }
	scripts/version.sh set "${NEW_VERSION}"

check-version: ## Check that nettools.yaml, README.md and CHANGELOG.md match the VERSION file
	@scripts/version.sh check

##@ Release

release: check-version ## Create and push the git tag vVERSION (from the VERSION file), which triggers the publish workflow
	make requirements
	if [ -n "$$(git status --porcelain)" ]; then \
		echo "[ERROR] Working tree is not clean. Commit or stash your changes before releasing."; \
		exit 1; \
	fi
	if git rev-parse "v${VERSION}" >/dev/null 2>&1; then \
		echo "[ERROR] Tag v${VERSION} already exists. Bump the VERSION file first."; \
		exit 1; \
	fi
	git tag -a "v${VERSION}" -m "Release v${VERSION}"
	git push origin "v${VERSION}"

image: ## Build and push the multi-arch image (VERSION and latest tags) and scan it with Trivy
	make requirements
	if [ ! -f "${PATH_DOCKERFILE}" ]; then
		echo "[ERROR] File not found: ${PATH_DOCKERFILE}"
		exit 1
	fi

	read -rp 'Username of Docker Hub: ' DOCKER_HUB_ACCOUNT
	read -rsp 'Password of Docker Hub: ' DOCKER_HUB_PASSWORD
	docker login -u "$${DOCKER_HUB_ACCOUNT}" -p "$${DOCKER_HUB_PASSWORD}"

	docker buildx create --use --platform="${SUPPORTED_PLATFORMS}" --name multi-platform-builder
	docker buildx build --push --platform="${SUPPORTED_PLATFORMS}" -t "$${DOCKER_HUB_ACCOUNT}/${APP_NAME}:${VERSION}" .
	docker buildx build --push --platform="${SUPPORTED_PLATFORMS}" -t "$${DOCKER_HUB_ACCOUNT}/${APP_NAME}:latest" .
	mkdir -p /tmp/caches
	docker run --rm -v /var/run/docker.sock:/var/run/docker.sock -v /tmp/caches:/root/.cache/ aquasec/trivy image "$${DOCKER_HUB_ACCOUNT}/${APP_NAME}:${VERSION}"

##@ Local container

container: ## Run the published image locally (interactive bash)
	make requirements
	read -rp 'Username of Docker Hub: ' DOCKER_HUB_ACCOUNT

	docker run -it --rm --name "${APP_NAME}" "$${DOCKER_HUB_ACCOUNT}/${APP_NAME}:${VERSION}" /bin/bash

logs: ## Follow the logs of the nettools container
	make requirements
	docker logs -f "${APP_NAME}"

down: ## Force-remove the nettools container
	make requirements
	docker rm -f "${APP_NAME}"

##@ Kind cluster (local validation)

# Creates a local kind cluster (1 control-plane + 2 workers, Kubernetes v1.37)
# defined in kind-config.yaml.
kind-create: ## Create the local kind cluster from kind-config.yaml (idempotent)
	make requirements
	command -v kind >/dev/null || { echo "[ERROR] Please install kind"; exit 1; }
	if kind get clusters 2>/dev/null | grep -qx "${KIND_CLUSTER_NAME}"; then
		echo "[INFO] Kind cluster ${KIND_CLUSTER_NAME} already exists"
	else
		kind create cluster --config "${KIND_CONFIG}" --wait 180s
	fi
	kubectl --context "${KUBE_CONTEXT}" get nodes -o wide

# Deletes the local kind cluster.
kind-delete: ## Delete the local kind cluster
	command -v kind >/dev/null || { echo "[ERROR] Please install kind"; exit 1; }
	kind delete cluster --name "${KIND_CLUSTER_NAME}"

# Loads a locally built image (the one referenced in nettools.yaml) into the
# kind cluster, useful to test a version not yet published on Docker Hub.
# Build it before with: docker build -t aeciopires/nettools:<VERSION> .
kind-load: ## Load the locally built image referenced in nettools.yaml into kind
	command -v kind >/dev/null || { echo "[ERROR] Please install kind"; exit 1; }
	kind load docker-image "$$(awk '/image:/ {print $$NF; exit}' ${PATH_MANIFEST})" --name "${KIND_CLUSTER_NAME}"

# Applies the nettools.yaml Deployment in the kind cluster.
deploy: ## Apply nettools.yaml in the kind cluster and wait for the rollout
	command -v kubectl >/dev/null || { echo "[ERROR] Please install kubectl"; exit 1; }
	kubectl --context "${KUBE_CONTEXT}" apply -f "${PATH_MANIFEST}" -n "${NAMESPACE}"
	kubectl --context "${KUBE_CONTEXT}" rollout status deploy/nettools -n "${NAMESPACE}" --timeout=180s
	kubectl --context "${KUBE_CONTEXT}" get pods -l app=nettools -n "${NAMESPACE}" -o wide

# Removes the nettools.yaml Deployment from the kind cluster.
undeploy: ## Delete nettools.yaml from the kind cluster
	command -v kubectl >/dev/null || { echo "[ERROR] Please install kubectl"; exit 1; }
	kubectl --context "${KUBE_CONTEXT}" delete -f "${PATH_MANIFEST}" -n "${NAMESPACE}" --ignore-not-found
