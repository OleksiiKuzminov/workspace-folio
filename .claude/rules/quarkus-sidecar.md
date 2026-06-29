---
description: Conventions for the folio-module-sidecar (Quarkus / Vert.x authz proxy)
globs: ["folio-module-sidecar/**"]
---

# Quarkus sidecar conventions (Eureka)

- Java 21, Quarkus on Vert.x. This is reactive, event-loop code — NO Spring idioms,
  no blocking calls on the event loop (offload blocking work explicitly).
- Acts as a per-module authz proxy with an ingress + egress filter chain:
  - Ingress: validate the Keycloak-issued JWT, then enforce UMA permissions (RPT) before
    forwarding the request to the wrapped module.
  - Egress: propagate the required headers/tokens to downstream calls.
- RPT (Requesting Party Token) results are cached in a Caffeine cache — respect the cache
  key and TTL semantics; a stale/over-broad key is an authz bug.
- Keep config in `application.properties` / MicroProfile Config; don't hardcode endpoints.
- Tests: Quarkus test framework; prefer `@QuarkusTest` integration coverage for filter logic.
