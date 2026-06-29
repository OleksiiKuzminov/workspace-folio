# FOLIO Eureka — Repo registry & relationships

The "what talks to what" map for the workspace. Each repo below is cloned as a
gitignored subdirectory by `setup.sh` (see `repos.txt`). This file is the
session-agnostic index; deep internals live in `docs/eureka-platform-context.md`.

> Reminder: a session only knows the repos it has actually read. This file tells
> you which repo to open for a given concern — it is not a substitute for reading.

## Shared foundation

| Repo | Role | Stack |
|---|---|---|
| `applications-poc-tools` | Shared auth / integration / testing foundation + reusable code. Inspect early when an auth/security/test pattern recurs across repos | Java |

## Manager services (Spring Boot, Java 21)

| Repo | Role | Key dependencies |
|---|---|---|
| `mgr-applications` | Registry of Application Descriptors (groups of modules + interfaces); main discovery/bootstrap source for runtime routing | PostgreSQL |
| `mgr-tenants` | Tenant lifecycle + tenant lookup | PostgreSQL, Keycloak (realm per tenant) |
| `mgr-tenant-entitlements` | Enable/upgrade/revoke Applications for tenants | mgr-applications, mgr-tenants, folio-flow-engine, Kafka |

## Application modules (Spring Boot, Java 21)

| Repo | Role | Notes |
|---|---|---|
| `mod-roles-keycloak` | Roles / capabilities / policies | Dual-write PostgreSQL + Keycloak with compensating rollback; consumes `CapabilityEvent` |
| `mod-users-keycloak` | User management bridged to Keycloak | |
| `mod-login-keycloak` | Login / credential flows via Keycloak | |
| `mod-scheduler` | Scheduled-job runner (cron/timers) | Spring Boot 4, Quartz (clustered), PostgreSQL, Kafka; consumes `EntitlementEvent` to enable/disable timers; runs jobs as authenticated calls with Keycloak token impersonation |

## Platform / gateway

| Repo | Role | Notes |
|---|---|---|
| `folio-module-sidecar` | Per-module authz proxy (ingress/egress) | Quarkus / Vert.x; validates Keycloak JWT/UMA, caches RPT (Caffeine) |
| `folio-kong` | API gateway (routing) — FOLIO-customized Kong | Docker image: Dockerfile + config; declarative config via `deck`, `auth-headers-manager` plugin. Routes external requests to module sidecars. Not a JVM app |
| `folio-keycloak` | Identity provider (authN/Z) — FOLIO-customized Keycloak | Docker image: Dockerfile + startup/config scripts (Keycloak 26.x); may include custom SPI providers. Not a JVM app |

## Event & data flow (high level)

```
mgr-tenant-entitlements ──(folio-flow-engine Stages, rollback on failure)──> install/upgrade/revoke
        │  publishes Kafka
        ├── CapabilityEvent              ──> mod-roles-keycloak (roles/capabilities)
        ├── ScheduledJobEvent + EntitlementEvent ──> mod-scheduler (register / enable / disable timers)
        └── SystemUserEvent              ──> (system-user provisioning)

mgr-applications ──(KongDiscoveryListener: services + routes from module descriptors)──> folio-kong

client ──> folio-kong (route) ──> folio-module-sidecar (ingress)
                                      │  validate JWT + UMA via folio-keycloak
                                      └──> wrapped module
```

## Trackers

Jira — one project per repo (plus the platform-wide `EUREKA`):

| Repo | Jira | Repo | Jira |
|---|---|---|---|
| applications-poc-tools | `APPPOCTOOL` | mod-users-keycloak | `MODUSERSKC` |
| mgr-applications | `MGRAPPS` | mod-login-keycloak | `MODLOGINKC` |
| mgr-tenants | `MGRTENANT` | folio-module-sidecar | `MODSIDECAR` |
| mgr-tenant-entitlements | `MGRENTITLE` | folio-kong | `KONG` |
| mod-scheduler | `MODSCHED` | folio-keycloak | `KEYCLOAK` |
| mod-roles-keycloak | `MODROLESKC` | platform-wide | `EUREKA` |

- Confluence: `FOLIJET`, `REL`
