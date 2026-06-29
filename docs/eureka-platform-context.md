# Eureka platform — deep architecture context

> Referenced on demand (e.g. `@docs/eureka-platform-context.md`). Read this when you
> need module internals; keep the root `AGENTS.md` lean and point here instead.

## Why Eureka exists

Eureka is the next-generation FOLIO backend. It replaces the **Okapi** API gateway
and its proprietary auth with industry-standard building blocks:

- **Keycloak** — authentication and authorization (OIDC, realms per tenant, UMA
  permissions). Replaces Okapi's bespoke permission model. Shipped here as the
  FOLIO-customized `folio-keycloak` Docker image.
- **Kong Gateway (OSS)** — request routing / API gateway. Replaces Okapi's routing.
  Shipped here as the FOLIO-customized `folio-kong` Docker image.
- **Per-module Quarkus sidecar** (`folio-module-sidecar`) — an authz proxy deployed
  next to each module that validates tokens and enforces permissions, so modules
  themselves stay auth-agnostic.

Modules are grouped into **Applications** (versioned bundles of module + interface
descriptors). Applications are the unit of install/upgrade for a tenant.

## The three manager services

### mgr-applications
Registry of **Application Descriptors**: which modules (and which interface versions)
make up an application. The source of truth other managers query when resolving what
to install, and the main discovery/bootstrap source for runtime routing. It pushes module
discovery into **Kong** via a `KongDiscoveryListener` — upserting Kong services from a
module's location and creating routes from the module descriptor's handlers (gated by
`routemanagement.enable`; `FAR_MODE`/registry-only mode disables Kong integration). Spring
Boot 4, PostgreSQL.

### mgr-tenants
Owns tenant lifecycle and lookup. Each tenant maps to a Keycloak realm. Other services
resolve tenant context through it.

### mgr-tenant-entitlements
Orchestrates **entitlements** — enabling, upgrading, and revoking Applications for a
tenant. Install/upgrade/revoke is run as an ordered sequence of **Stages** through
**folio-flow-engine**, each Stage having a forward action and a compensating rollback.
Flags like `ignoreErrors` and `purge` change stage behavior and are load-bearing: with
`ignoreErrors=false` (default) a stage failure triggers rollback that returns the system to
its initial state — uninstalling installed modules, deleting created Kong routes, and
deleting created Keycloak resources. Publishes Kafka events consumed downstream:
`CapabilityEvent` → mod-roles-keycloak, `ScheduledJobEvent` + `EntitlementEvent` →
mod-scheduler, `SystemUserEvent` → system-user provisioning.

## Runtime request path

```
client
  └─> folio-kong (routing)
        └─> folio-module-sidecar (ingress)
              ├─ validate Keycloak JWT (issued by folio-keycloak)
              ├─ enforce UMA permissions (RPT, Caffeine-cached)
              └─> wrapped module (business logic, auth-agnostic)
```

The sidecar's **egress** path propagates required tokens/headers when a module calls
another module.

## Application modules

- **mod-roles-keycloak** — roles, capabilities, capability sets, policies. Uses a
  **dual-write** pattern: state is written to both PostgreSQL and Keycloak, with a
  compensating rollback if either side fails. Both sides + the rollback path must be
  preserved in any change. Consumes `CapabilityEvent` from mgr-tenant-entitlements.
- **mod-users-keycloak** — user records bridged to Keycloak users.
- **mod-login-keycloak** — login / credential flows backed by Keycloak.
- **mod-scheduler** — runs scheduled jobs / timers. Spring Boot 4, Java 21,
  **Quartz** (clustered execution), PostgreSQL, Kafka. Consumes `ScheduledJobEvent`
  (from `_timer` interfaces in a module descriptor) to register jobs and `EntitlementEvent`
  to enable/disable a tenant's timers. Executes each job as an authenticated HTTP call
  routed through the gateway, using **Keycloak token impersonation** so the job runs
  with the correct user context. Multi-tenancy via separate DB schemas.

## Shared foundation

- **applications-poc-tools** — shared auth, integration, and testing helpers plus
  reusable foundation code used across the managers and modules. When the same auth,
  security, or test pattern shows up in more than one repo, look here first before
  re-implementing.

## Cross-cutting patterns

- **Transactional outbox** for reliable Kafka publishing — never publish to Kafka
  inline inside a DB transaction; write to the outbox and let the relay publish.
- **folio-flow-engine** — generic ordered-stage executor with rollback; the backbone
  of entitlement orchestration.
- **CQL → JPA** filtering via `JpaCqlRepository` in the Spring modules.

## Platform infrastructure (Docker image builds, not JVM apps)

- **folio-kong** — the FOLIO build of Kong Gateway. A Docker image layering
  FOLIO-specific config on top of the official Kong image: environment settings in the
  `Dockerfile`, config files under a `config/` dir, declarative routing managed with
  **`deck`**, and the **`auth-headers-manager`** plugin enabled. Routes external
  requests (Stripes UI, scripts) to the module sidecars. No Java/business logic to
  navigate — treat changes as Dockerfile + Kong/`deck` configuration.
- **folio-keycloak** — the FOLIO build of Keycloak (26.x). A Docker image bundling the
  startup/config scripts and settings FOLIO expects (the stock Keycloak image is
  missing them); may include custom **SPI providers**. Treat changes as Dockerfile +
  config scripts (+ any SPI extension code).

## Trackers

- Jira, one project per repo: `APPPOCTOOL` (applications-poc-tools),
  `MGRAPPS` (mgr-applications), `MGRTENANT` (mgr-tenants), `MGRENTITLE` (mgr-tenant-entitlements),
  `MODSCHED` (mod-scheduler), `MODROLESKC` (mod-roles-keycloak), `MODUSERSKC` (mod-users-keycloak),
  `MODLOGINKC` (mod-login-keycloak), `MODSIDECAR` (folio-module-sidecar), `KONG` (folio-kong),
  `KEYCLOAK` (folio-keycloak); plus `EUREKA` (platform-wide).
- Confluence: `FOLIJET`, `REL`.
