---
name: containers
description: Conventions for Dockerfiles and local container setups. Use when containerising a service or changing local dev environments.
---

# Containers

- Base images: official images only (`swift:<version>-jammy` to build, `-slim` to run; `node:<version>-alpine`), pinned by digest.
- Multi-stage builds, so the final image has no build tools.
- Run as a non-root user, with a read-only filesystem where possible.
- One process per container.
- Config through environment variables. Secrets through mounts or a secret store, never baked into the image.
- A health check is defined.
- Local dev: `docker compose -p "wt-$NAME" up`, with ports and project name taken from the worktree (see `worktree-workflow`).
- Scan images in CI: Trivy (`trivy image --exit-code 1 --severity HIGH,CRITICAL`).
