---
name: sidecar-request-flow
description: Trace and reason about the folio-module-sidecar ingress/egress filter chain (Keycloak JWT + UMA validation, Caffeine RPT cache). Use when debugging auth failures, 401/403s, or token propagation around a module.
---

# folio-module-sidecar request flow

The sidecar is a per-module **authz proxy** (Quarkus / Vert.x). It wraps a module so the
module stays auth-agnostic. Reactive, event-loop code — no blocking on the event loop.

## Ingress (request coming in to the module)
1. Kong (the `folio-kong` gateway) routes the request to the sidecar.
2. Sidecar **validates the Keycloak JWT** (issued by `folio-keycloak`; checks signature,
   issuer, expiry, tenant/realm).
3. Sidecar **enforces UMA permissions** — obtains/validates the **RPT** (Requesting Party
   Token) for the requested resource+scope. Results are **cached in Caffeine** keyed by the
   relevant identity + resource; respect the cache key and TTL.
4. On success, forwards to the wrapped module. On failure, returns 401 (bad/absent token) or
   403 (authenticated but not permitted).

## Egress (module calling another module)
- Sidecar propagates the required tokens/headers downstream so the next hop's sidecar can
  re-validate. A missing/incorrect propagated header is a common cause of downstream 401s.

## Debugging an auth failure
- **401 at ingress**: token missing, expired, wrong realm/issuer, or clock skew. Check what
  Kong forwarded and what the sidecar expects.
- **403 at ingress**: JWT is valid but UMA/RPT denies the resource+scope. Check the role →
  capability mapping (mod-roles-keycloak) and whether the RPT cache is serving a **stale**
  entry — an over-broad or stale cache key is an authz bug.
- **Downstream 401 on a module-to-module call**: egress propagation dropped a header/token.
- Distinguish a sidecar bug from a Keycloak config issue (realm, client, policy) before
  editing code.

## When changing sidecar code
- Keep it non-blocking; offload blocking work off the event loop.
- Be deliberate about the Caffeine cache key/TTL — correctness over hit-rate.
- Config via `application.properties` / MicroProfile Config; don't hardcode endpoints.
- Test filter logic with `@QuarkusTest` integration coverage.
