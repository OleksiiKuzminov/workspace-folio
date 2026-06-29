# FOLIO Eureka — Workspace (multi-repo bootstrap)

This directory is a bootstrap workspace, NOT a code repo. Each subdirectory is a
separately-cloned FOLIO repo. Before any git operation, confirm the repo root with
`git rev-parse --show-toplevel`. State which repo you're working in.

## What Eureka is
Next-gen FOLIO backend replacing the Okapi gateway with Keycloak (authN/Z),
Kong Gateway OSS (routing), and a per-module Quarkus sidecar (authz proxy).
Modules are grouped into Applications managed by three services:
mgr-applications, mgr-tenants, mgr-tenant-entitlements.

## Repos (relationships: see @WORKSPACE.md)
- mgr-applications / mgr-tenants / mgr-tenant-entitlements — manager services (Spring Boot, Java 21)
- folio-module-sidecar — auth proxy (Quarkus / Vert.x, Java 21)
- mod-roles-keycloak / mod-users-keycloak / mod-login-keycloak — Keycloak-backed modules
- eureka-setup — local dev CLI (Go);  eureka-platform-bootstrap — Docker Compose

## Always
- Java 21 on all JVM modules. Per-repo build/test commands live in each repo's CLAUDE.md.
- Stack conventions are in .claude/rules/ and load automatically by file path.
- For symbol navigation on .java and .go files, prefer the LSP tool (go-to-definition,
  go-to-implementation, find-references, call hierarchy) over grep; use grep/glob for discovery.
- Deep architecture reference: docs/eureka-platform-context.md — read it when you need module internals (Claude can @-import it; other tools open it on demand).
- Trackers: Jira MGRAPPS / MGRTENANT / MGRENTITLE / EUREKA; Confluence FOLIJET, REL.

## Don't
- Don't assume cross-repo context — a session only knows what it has read this session.
- Don't make architectural decisions silently; when two approaches are viable, present both.
- Don't refactor unrelated code; keep changes minimal and scoped to the task.
