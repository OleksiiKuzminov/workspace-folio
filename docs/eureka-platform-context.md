# Eureka platform — deep architecture context

> Referenced on demand (e.g. `@docs/eureka-platform-context.md`). Read this when you
> need module internals; keep the root `AGENTS.md` lean and point here instead.

## Why Eureka exists

Eureka is the next-generation FOLIO backend. It replaces the **Okapi** API gateway
and its proprietary auth with industry-standard building blocks:

- **Keycloak** — authentication and authorization (OIDC, realms per tenant, UMA
  permissions). Replaces Okapi's bespoke permission model.
- **Kong Gateway (OSS)** — request routing / API gateway. Replaces Okapi's routing.
- **Per-module Quarkus sidecar** (`folio-module-sidecar`) — an authz proxy deployed
  next to each module that validates tokens and enforces permissions, so modules
  themselves stay auth-agnostic.

Modules are grouped into **Applications** (versioned bundles of module + interface
descriptors). Applications are the unit of install/upgrade for a tenant.

## The three manager services

### mgr-applications
Registry of **Application Descriptors**: which modules (and which interface versions)
make up an application. The source of truth other managers query when resolving what
to install. Spring Boot, PostgreSQL.

### mgr-tenants
Owns tenant lifecycle and lookup. Each tenant maps to a Keycloak realm. Other services
resolve tenant context through it.

### mgr-tenant-entitlements
Orchestrates **entitlements** — enabling, upgrading, and revoking Applications for a
tenant. Install/upgrade/revoke is run as an ordered sequence of **Stages** through
**folio-flow-engine**, each Stage having a forward action and a compensating rollback.
Flags like `ignoreErrors` and `purge` change stage behavior and are load-bearing.
Publishes Kafka events (`CapabilityEvent`, `SystemUserEvent`) consumed downstream.

## Runtime request path

```
client
  └─> Kong (routing)
        └─> folio-module-sidecar (ingress)
              ├─ validate Keycloak JWT
              ├─ enforce UMA permissions (RPT, Caffeine-cached)
              └─> wrapped module (business logic, auth-agnostic)
```

The sidecar's **egress** path propagates required tokens/headers when a module calls
another module.

## Keycloak-backed modules

- **mod-roles-keycloak** — roles, capabilities, capability sets, policies. Uses a
  **dual-write** pattern: state is written to both PostgreSQL and Keycloak, with a
  compensating rollback if either side fails. Both sides + the rollback path must be
  preserved in any change. Consumes `CapabilityEvent` from mgr-tenant-entitlements.
- **mod-users-keycloak** — user records bridged to Keycloak users.
- **mod-login-keycloak** — login / credential flows backed by Keycloak.

## Cross-cutting patterns

- **Transactional outbox** for reliable Kafka publishing — never publish to Kafka
  inline inside a DB transaction; write to the outbox and let the relay publish.
- **folio-flow-engine** — generic ordered-stage executor with rollback; the backbone
  of entitlement orchestration.
- **CQL → JPA** filtering via `JpaCqlRepository` in the Spring modules.

## Local development

- **eureka-setup** (`eureka-cli`, Go) provisions the local platform; config under
  `~/.eureka/`. Requires Docker/Rancher with dockerd.
- **eureka-platform-bootstrap** — Docker Compose for Keycloak, Kong, Kafka, PostgreSQL.
- **app-platform-minimal / app-platform-complete / app-edge-complete** — application
  bundles used to populate a local environment.

## Trackers

- Jira: `MGRAPPS` (mgr-applications), `MGRTENANT` (mgr-tenants),
  `MGRENTITLE` (mgr-tenant-entitlements), `EUREKA` (platform-wide).
- Confluence: `FOLIJET`, `REL`.
