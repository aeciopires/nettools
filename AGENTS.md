# Agent Instructions

## Repository purpose
This repo builds and publishes a small multi-arch Docker image named `nettools` with a curated set of networking and troubleshooting utilities installed on Alpine Linux.

## What agents should know
- The project is primarily Docker packaging and release automation.
- The source of truth is the `Dockerfile`, `Makefile`, and `README.md`.
- Image version is controlled by `VERSION` in `Makefile`.
- Release builds are triggered by Git tag pushes matching `v*.*.*` via `.github/workflows/docker-publish.yml`.

## Build and validation
Use the existing make targets when working locally:
- `make requirements` verifies required CLI tools are installed.
- `make image` builds and pushes the Docker image using `docker buildx`.
- `make container` runs the published image locally.
- `make logs` and `make down` manage the container lifecycle.

## Documentation and conventions
- Link to existing docs rather than duplicate them.
- Refer to `README.md` for usage instructions and image metadata.
- Refer to `CONTRIBUTING.md` for contribution flow.
- Refer to `REQUIREMENTS.md` for development prerequisites.

## When updating the repo
- If adding or removing tools, update `Dockerfile` and `README.md` as indicated in the docs.
- If bumping a release, update `VERSION` in `Makefile` and add a changelog entry to `CHANGELOG.md`.
- Keep Docker Hub publishing details aligned with GitHub Actions workflow semantics.

## Notes for AI agents
- There is no application code beyond packaging and Docker configuration.
- Avoid proposing changes that require new runtime logic; focus on container build, docs, and release flow.
- Use the Dockerfile package list and Makefile build logic as the authoritative source.
