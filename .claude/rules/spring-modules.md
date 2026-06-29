---
description: Conventions for Spring Boot manager services and application modules
globs: ["mgr-applications/**", "mgr-tenants/**", "mgr-tenant-entitlements/**", "mod-*-keycloak/**", "mod-scheduler/**"]
---

# Spring Boot module conventions (Eureka)

- Java 21, Spring Boot 3 (mgr-tenant-entitlements and mod-scheduler are on Spring Boot 4).
  Liquibase for schema.
- Layered architecture: Controllers → Services → Repositories. CQL filtering via JpaCqlRepository.
- Reliable events use the transactional outbox pattern — don't publish to Kafka inline in a tx.
- mod-roles-keycloak uses a dual-write pattern (PostgreSQL + Keycloak) with compensating
  rollback on failure — preserve both sides and the rollback path in any change.
- mgr-tenant-entitlements orchestrates installs via folio-flow-engine (ordered Stages with
  rollback). Treat stage ordering and the ignoreErrors/purge flags as load-bearing.
- mod-scheduler uses Quartz (clustered) for timers; it consumes EntitlementEvent to
  enable/disable a tenant's jobs and runs each job as an authenticated call with Keycloak
  token impersonation. Preserve the impersonation/user-context path and Quartz job identity.
- Tests: JUnit 5 + Mockito with strict stubbing (no lenient mode); Arrange-Act-Assert.
