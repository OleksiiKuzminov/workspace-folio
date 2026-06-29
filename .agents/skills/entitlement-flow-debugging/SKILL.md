---
name: entitlement-flow-debugging
description: Debug mgr-tenant-entitlements install/upgrade/revoke flows that run through folio-flow-engine Stages with rollback. Use when an entitlement operation fails, partially applies, or leaves a tenant in an inconsistent state.
---

# Debugging entitlement flows (mgr-tenant-entitlements)

Entitlement operations (enable / upgrade / revoke an Application for a tenant) execute
as an ordered sequence of **folio-flow-engine Stages**, each with a forward action and a
compensating rollback. Failures are about *which stage failed* and *whether rollback ran*.

## First, establish the facts
1. Which operation? (enable / upgrade / revoke) and which Application + tenant.
2. Which **Stage** failed? Find it in the flow logs / the persisted flow status.
3. Did rollback run for the already-completed stages, or was it suppressed?
4. What were the flags: `ignoreErrors`, `purge`? They change behavior materially.

## Walk the flow
- Locate the flow definition (the ordered list of Stages for this operation) in
  `mgr-tenant-entitlements`. Stage ordering is load-bearing — note dependencies.
- For the failing Stage, read both the forward action and its rollback. A "stuck" tenant
  is usually a forward action that partially applied and a rollback that didn't fully undo.
- Cross-check downstream effects: entitlements publish Kafka events — `CapabilityEvent` →
  `mod-roles-keycloak` (roles/capabilities), `ScheduledJobEvent` + `EntitlementEvent` →
  `mod-scheduler` (register / enable / disable timers), `SystemUserEvent` → system-user
  provisioning. A flow that "succeeded" but left roles or scheduled jobs wrong may be a
  consumer issue, not a flow issue — check the outbox/relay and the consumer.
- Rollback (when `ignoreErrors=false`) undoes the whole install: uninstalls modules, deletes
  the created Kong routes, and deletes the created Keycloak resources. A "stuck" tenant is
  often one of those three only partially undone — check all three, not just the DB.

## Common failure shapes
- **Partial apply, no rollback**: `ignoreErrors=true` let the flow continue past a failed
  stage. Confirm whether that was intended.
- **Rollback failed too**: compensating action threw — tenant left inconsistent. Identify the
  exact resource (DB row, Keycloak object) that needs manual reconciliation.
- **Dependency on mgr-applications / mgr-tenants**: a stage that resolves the App Descriptor
  or tenant context fails if those services are unreachable or the descriptor is missing.

## Output of a debugging session
- The failing Stage and the precise reason.
- Whether rollback ran and what state it left behind.
- A concrete remediation: re-run with which flags, or manual reconciliation steps.
- If the bug is in stage code, the minimal fix that preserves ordering + rollback.
