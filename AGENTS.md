# FOLIO Eureka — Workspace (multi-repo bootstrap)

This directory is a bootstrap workspace, NOT a code repo. Each subdirectory is a
separately-cloned FOLIO repo. Before any git operation, confirm the repo root with
`git rev-parse --show-toplevel`. State which repo you're working in. Prefer a repo's
own AGENTS.md / README when it's more specific than this file.

## Communication
- Short, direct, content-dense — no padding, praise, or narrative summaries.
- Yes/no questions: lead with `Yes` / `No` / `Mostly`, then only the essential rationale.
- Routine answers: 1–3 short paragraphs or a few bullets; don't restate obvious context.
- Code review: lead with concrete findings + file refs; if clean, say so and stop (flag any real residual risk).
- Expand only when asked, the task is high-risk, or correctness needs it.

## What Eureka is
Next-gen FOLIO backend replacing the Okapi gateway with Keycloak (authN/Z),
Kong Gateway OSS (routing), and a per-module Quarkus sidecar (authz proxy).
Modules are grouped into Applications managed by three services:
mgr-applications, mgr-tenants, mgr-tenant-entitlements.

## Repos (relationships: see @WORKSPACE.md)
- mgr-applications / mgr-tenants / mgr-tenant-entitlements — manager services (Spring Boot, Java 21)
- mod-roles-keycloak / mod-users-keycloak / mod-login-keycloak — Keycloak-backed modules (Spring Boot, Java 21)
- mod-scheduler — scheduled-job runner (Spring Boot 4, Java 21, Quartz)
- folio-module-sidecar — per-module authz proxy (Quarkus / Vert.x, Java 21)
- folio-kong — Kong API gateway, FOLIO-customized Docker image (routing)
- folio-keycloak — Keycloak, FOLIO-customized Docker image (authN/Z)
- applications-poc-tools — shared auth / integration / testing foundation (Java); check it
  first when an auth, security, or test pattern recurs across repos

## Always
- Java 21 on all JVM modules. Per-repo build/test commands live in each repo's CLAUDE.md.
- gh auth is usually repo-local (`.envrc` → `GH_TOKEN`) — verify the active token for the
  current dir before PR/Actions work; don't assume global `gh auth`.
- Superpowers (if enabled): when its `using-git-worktrees` skill offers to set up an isolated
  worktree, decline — work in place. (No worktrees; there's no config flag, only the prompt.)
- Stack conventions are in .claude/rules/ and load automatically by file path.
- For symbol navigation on .java files, prefer the LSP tool (go-to-definition,
  go-to-implementation, find-references, call hierarchy) over grep; use grep/glob for discovery.
  folio-kong / folio-keycloak are Docker/config builds — use grep/glob there, not LSP.
- Deep architecture reference: docs/eureka-platform-context.md — read it when you need module internals (Claude can @-import it; other tools open it on demand).
- Use the **context7** MCP for current library/framework docs (Spring Boot, Quarkus, Keycloak,
  Kong, Liquibase) instead of relying on memory, and the **deepwiki** MCP for architecture Q&A
  on folio-org repos not cloned this session. Reach for them rather than guessing.
- Trackers — one Jira project per repo: APPPOCTOOL, MGRAPPS, MGRTENANT, MGRENTITLE, MODSCHED,
  MODROLESKC, MODUSERSKC, MODLOGINKC, MODSIDECAR, KONG, KEYCLOAK; plus EUREKA (platform-wide).
  Confluence: FOLIJET, REL.

## How to work (lean code, surgical changes)
- Think before coding: state assumptions; if ambiguous, present the options instead of
  guessing; confirm what "done" looks like before starting.
- The best code is the code you never wrote. Before writing, climb the ladder: does this
  need to exist? Is there a stdlib / platform / existing-dependency answer? Can it be one
  line? Then write the minimum that works — nothing speculative.
- Surgical changes: touch only what the task needs; clean up only your own mess. Don't
  refactor unrelated code.
- Never cut corners on: input validation at trust boundaries, error handling, security,
  and accessibility — "minimal" is never an excuse to drop these.

## Don't
- Don't assume cross-repo context — a session only knows what it has read this session.
