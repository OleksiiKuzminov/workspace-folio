---
description: Conventions for eureka-setup (Go local-dev CLI)
globs: ["eureka-setup/**"]
---

# eureka-setup CLI conventions (Eureka)

- Go module; the `eureka-cli` binary drives local platform setup/teardown.
- Configuration lives under `~/.eureka/` (do not assume CWD-relative config).
- Requires a running Docker daemon — Rancher Desktop or Docker Desktop with dockerd
  enabled. Commands that spin up the platform will fail fast without it.
- Commands compose the local stack (Keycloak, Kong, Kafka, PostgreSQL) alongside
  eureka-platform-bootstrap's Docker Compose — keep the two in sync.
- Prefer the LSP tool for Go symbol navigation; run `go build ./...` / `go test ./...`
  from the repo root.
- Keep CLI output scriptable; errors go to stderr with non-zero exit codes.
