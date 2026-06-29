# FOLIO Eureka — Repo registry & relationships

The "what talks to what" map for the workspace. Each repo below is cloned as a
gitignored subdirectory by `setup.sh` (see `repos.txt`). This file is the
session-agnostic index; deep internals live in `docs/eureka-platform-context.md`.

> Reminder: a session only knows the repos it has actually read. This file tells
> you which repo to open for a given concern — it is not a substitute for reading.

## Manager services (Spring Boot 3 / 4, Java 21)

| Repo | Role | Key dependencies |
|---|---|---|
| `mgr-applications` | Registry of Application Descriptors (groups of modules + interfaces) | PostgreSQL |
| `mgr-tenants` | Tenant lifecycle + tenant lookup | PostgreSQL, Keycloak (realm per tenant) |
| `mgr-tenant-entitlements` | Enable/upgrade/revoke Applications for tenants | mgr-applications, mgr-tenants, folio-flow-engine, Kafka |

## Runtime / gateway

| Repo | Role | Notes |
|---|---|---|
| `folio-module-sidecar` | Per-module authz proxy (ingress/egress) | Quarkus / Vert.x; validates Keycloak JWT/UMA, caches RPT |
| `eureka-platform-bootstrap` | Local platform via Docker Compose | Keycloak, Kong, Kafka, PostgreSQL |

## Keycloak-backed modules (Spring Boot, Java 21)

| Repo | Role | Notes |
|---|---|---|
| `mod-roles-keycloak` | Roles / capabilities / policies | Dual-write PostgreSQL + Keycloak with compensating rollback |
| `mod-users-keycloak` | User management bridged to Keycloak | |
| `mod-login-keycloak` | Login / credential flows via Keycloak | |

## Tooling & bundles

| Repo | Role | Notes |
|---|---|---|
| `eureka-setup` | Local dev CLI | Go; config under `~/.eureka/`; needs Docker/Rancher dockerd |
| `app-platform-minimal` | Minimal application bundle | Application descriptors only |
| `app-platform-complete` | Full platform application bundle | |
| `app-edge-complete` | Edge-module application bundle | |

## Event & data flow (high level)

```
mgr-tenant-entitlements ──(folio-flow-engine Stages)──> install/upgrade/revoke
        │  publishes Kafka
        ├── CapabilityEvent  ──> mod-roles-keycloak
        └── SystemUserEvent  ──> (system-user provisioning)

client ──> Kong ──> folio-module-sidecar ──(JWT/UMA validate via Keycloak)──> module
```

## Trackers
- Jira: `MGRAPPS`, `MGRTENANT`, `MGRENTITLE`, `EUREKA`
- Confluence: `FOLIJET`, `REL`
