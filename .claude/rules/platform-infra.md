---
description: Conventions for the Eureka gateway/auth infrastructure images (folio-kong, folio-keycloak)
globs: ["folio-kong/**", "folio-keycloak/**"]
---

# Platform infrastructure conventions (Eureka)

These are **Docker image builds**, not JVM applications — there's no Spring/Quarkus app to
navigate. Changes are Dockerfile + config (+ scripts / SPI), so use grep/glob, not the LSP tool.

## folio-kong (API gateway / routing)
- FOLIO-customized Kong image: settings via environment variables in the `Dockerfile` and
  config files under `config/`.
- Routing is declarative, managed with **`deck`** — change the declarative config, don't
  hand-mutate a running gateway. The **`auth-headers-manager`** plugin is enabled in the image.
- Routes external requests (Stripes UI, scripts) to the module sidecars. Keep route/plugin
  changes in sync with what the sidecars expect.

## folio-keycloak (identity provider / authN/Z)
- FOLIO-customized Keycloak (26.x) image: bundles the startup/config scripts and settings
  FOLIO expects (the stock image lacks them). Defaults are tuned for FOLIO's OIDC behavior —
  don't flip them without checking what relies on the existing values.
- May include custom **SPI providers**. If you touch SPI code, build the provider jar into the
  image and keep the realm/config scripts consistent with it.

## Both
- Keep config externalized (env vars / mounted config), not baked into image layers where a
  deploy would need to override it. Pin the upstream base-image version deliberately.
