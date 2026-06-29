---
name: mod-roles-keycloak-dual-write
description: Checklist for changing mod-roles-keycloak code that writes to both PostgreSQL and Keycloak. Use when adding or modifying roles/capabilities/policies logic, to keep the dual-write and its compensating rollback correct.
---

# mod-roles-keycloak dual-write checklist

`mod-roles-keycloak` keeps state in **two systems**: PostgreSQL (the module's own DB) and
**Keycloak** (realm roles / authorization objects). Writes go to both, with a **compensating
rollback** if either side fails. Breaking the symmetry corrupts authz silently.

## Before changing dual-write code
- Identify both sides of the write: the JPA/repository call AND the Keycloak admin call.
- Identify the **order** (which system is written first) and the rollback that undoes the
  first side if the second fails.

## When adding/modifying a dual-write operation
- [ ] Write to both systems, or to neither — no path may commit one side and silently skip
      the other.
- [ ] Provide a compensating action for the first-written side, invoked when the second
      side fails.
- [ ] Make each side **idempotent** where possible (retries / replays must not duplicate).
- [ ] Preserve the existing ordering unless you have a reason; document it if you change it.
- [ ] Handle the "already exists" / "not found" cases on the Keycloak side explicitly — they
      are normal during retries and rollbacks.

## Events
- This module consumes `CapabilityEvent` from `mgr-tenant-entitlements`. If a change affects
  what capabilities exist, verify the consumer path stays consistent with the dual-write.

## Testing
- JUnit 5 + Mockito, strict stubbing, Arrange-Act-Assert.
- Cover the **failure-on-second-write** path explicitly and assert the rollback ran.
- Cover idempotency: applying the same operation twice yields the same state.

## Red flags in a diff
- A new write to PostgreSQL with no matching Keycloak write (or vice versa).
- A removed rollback / compensating action.
- A `try/catch` that swallows a Keycloak failure after the DB side already committed.
