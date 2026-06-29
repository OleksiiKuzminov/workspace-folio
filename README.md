# folio-eureka-workspace

A **one-command, shareable, multi-tool AI coding workspace** for the FOLIO Eureka
multi-repo backend. Clone this bootstrap repo, run `./setup.sh`, and use **Claude Code,
OpenCode, Codex, or GitHub Copilot** against every Eureka repo with the same
instructions, skills, and MCP servers.

This directory is a **bootstrap workspace, not a code repo**. `setup.sh` clones each
Eureka repo into it as a gitignored subdirectory; agents walk *up* to this root for
workspace-wide context while each repo stays a normal, separately-cloned git repo.

## Quick start

```bash
git clone https://github.com/OleksiiKuzminov/workspace-folio
cd workspace-folio
./setup.sh           # clones all repos + wires symlinks + installs tooling
claude               # (or opencode / codex / copilot) — start from the workspace root
/mcp                 # one-time: OAuth into Atlassian + GitHub
```

One command plus one per-tool login. The committed configs and the symlinks `setup.sh`
generates load automatically.

## The core idea

The instruction file is the anchor. **`AGENTS.md` is the cross-tool standard** that Codex,
OpenCode, and Copilot read natively; Claude Code reads `CLAUDE.md`, so `setup.sh` makes
`CLAUDE.md` a symlink to `AGENTS.md` — one source of truth. Each AI tool works on one
directory at a time, so a **bootstrap repo above the module repos** gives every tool
workspace-wide context without a monorepo.

---

## What's included

### 1. The repos (the working set `setup.sh` clones)

Listed in `repos.txt`; relationships in `WORKSPACE.md`; deep internals in
`docs/eureka-platform-context.md`. Java 21 across all JVM repos.

| Group | Repo | Role |
|---|---|---|
| **Foundation** | `applications-poc-tools` | Shared auth / integration / testing foundation (Java). Check first when an auth/security/test pattern recurs across repos |
| **Managers** (Spring Boot 4) | `mgr-applications` | Registry of Application Descriptors; discovery/bootstrap source that syncs routes into Kong |
| | `mgr-tenants` | Tenant lifecycle + Keycloak realm provisioning |
| | `mgr-tenant-entitlements` | Enable/upgrade/revoke Applications per tenant via folio-flow-engine (staged, with rollback) |
| **Modules** | `mod-roles-keycloak` | Roles/capabilities/policies; dual-write PostgreSQL + Keycloak (SB4) |
| | `mod-users-keycloak` | Users bridged to Keycloak; dual-write (SB 3.5) |
| | `mod-login-keycloak` | Login / credential flows via Keycloak (SB 3.5) |
| | `mod-scheduler` | Quartz scheduled jobs; runs each job with Keycloak token impersonation (SB4) |
| **Platform / gateway** | `folio-module-sidecar` | Per-module authz proxy (Quarkus/Vert.x): JWT + UMA validation, Caffeine RPT cache |
| | `folio-kong` | FOLIO-customized Kong gateway (Docker image; declarative config via `deck`) |
| | `folio-keycloak` | FOLIO-customized Keycloak (Docker image; startup/config scripts, optional SPI) |

The cloned repo directories are gitignored, so they're never nested-committed here.

> **Want only some repos?** Run the `setup-workspace` skill (or write a personal,
> gitignored `repos.local.txt`); `setup.sh` clones only those. Any folio-org repo name
> is valid, not just this curated list.

### 2. Instructions (what the agent reads every session)

| File | What it is |
|---|---|
| `AGENTS.md` | Canonical root instructions — lean (~60 lines): what Eureka is, the repo list, communication contract, lean-code working principles, MCP-usage nudge, and trackers. Claude reads it via the `CLAUDE.md` symlink; Codex/OpenCode/Copilot read `AGENTS.md` natively. |
| `WORKSPACE.md` | Repo registry + relationships ("what talks to what"), the event/request-flow diagram, and the per-repo Jira keys. |
| `docs/eureka-platform-context.md` | Deep architecture reference — read on demand (`@docs/...`), not loaded every session. |
| `docs/BLUEPRINT.md` | The full design rationale (all 13 sections), including the cross-tool compatibility map. |

#### Path-scoped rules (`.claude/rules/`) — load only when a matching file is touched

| Rule | Applies to | Covers |
|---|---|---|
| `spring-modules.md` | `applications-poc-tools`, `mgr-*`, `mod-*-keycloak`, `mod-scheduler` | Spring Boot version per repo, layered architecture, transactional outbox, dual-write, folio-flow-engine, JUnit 5/Mockito, single-IT-class test command |
| `quarkus-sidecar.md` | `folio-module-sidecar` | Reactive/Vert.x rules, ingress/egress filter chain, JWT/UMA, Caffeine RPT cache |
| `platform-infra.md` | `folio-kong`, `folio-keycloak` | These are Docker/config builds, not JVM apps — use grep/glob, not LSP; `deck` for Kong, SPI for Keycloak |

### 3. Skills (`.agents/skills/`) — single source, shared by all four tools

Codex reads `.agents/skills/` natively; `setup.sh` symlinks each folder into
`.claude/skills/` and `.opencode/skills/`; Copilot discovers them too.

| Skill | What it does |
|---|---|
| `setup-workspace` | Onboard a developer by cloning a **chosen subset** of Eureka repos and bootstrapping the workspace (writes `repos.local.txt`, runs `setup.sh`). |
| `entitlement-flow-debugging` | Debug `mgr-tenant-entitlements` install/upgrade/revoke flows — failing folio-flow-engine stages, rollback (uninstall modules, delete Kong routes, delete Keycloak resources), downstream Kafka consumers. |
| `mod-roles-keycloak-dual-write` | Checklist for changing dual-write (PostgreSQL + Keycloak) code so both sides + the compensating rollback stay correct; respects the Liquibase migration guard. |
| `sidecar-request-flow` | Trace the sidecar ingress/egress auth chain to debug 401/403s and token propagation. |

### 4. MCP servers (`.mcp.json`, mirrored in `opencode.json` + `.codex/config.toml`)

Four coding-relevant servers, no secrets committed (OAuth via `/mcp`). `AGENTS.md` nudges
the agent to actually use the last two instead of guessing.

| Server | Use |
|---|---|
| `atlassian` | Jira (the per-repo projects) + Confluence (FOLIJET, REL) |
| `github` | PR review/creation, issue + code search across `folio-org` |
| `context7` | Current, version-specific docs for Spring Boot, Quarkus, Keycloak, Kong, Liquibase |
| `deepwiki` | Architecture Q&A on `folio-org` repos **not** cloned into the current session |

### 5. Plugin: `eureka-toolkit` (Claude Code) — `folio-eureka-plugins/`

A bundled Claude Code plugin marketplace (registered from the local path by `setup.sh`
and `.claude/settings.json`). Carries the Claude-specific extras that don't port as skills:

- **Post-edit test hook** (`PostToolUse`) — **off by default**; opt in with
  `export EUREKA_TEST_HOOK=1`. When on, it runs a *fast unit-only* check (skips the
  integration suite + checkstyle) on the repo that owns the edited file. Thin wrapper over
  the shared `scripts/posttest.sh`, so OpenCode/Codex/Copilot hooks can reuse the same logic.
- **`/new-folio-module`** slash command — scaffold a new module to FOLIO conventions.

### 6. LSP

`.claude/settings.json` enables `jdtls@claude-code-lsps` (Java) for Claude; `setup.sh`
installs the `jdtls` binary; OpenCode uses its native `lsp` block. The Java repos benefit
from go-to-definition / find-references; `folio-kong` / `folio-keycloak` are Docker/config
builds, so grep/glob there instead.

### 7. Scripts

| Script | Purpose |
|---|---|
| `setup.sh` | One-command bootstrap: clone the selected repos (idempotent), register the local plugin marketplace + LSP, install `jdtls`, wire the cross-tool symlinks. Only `git` is required; `java` is warned-about. Optional Superpowers via `INSTALL_SUPERPOWERS=1`. |
| `ws-status.sh` | Show each cloned repo's branch + dirty state (the workspace doesn't manage branches). |
| `scripts/posttest.sh` | Shared, opt-in post-edit test gate each tool's hook calls. |

### 8. Per-tool config files

| File | Tool |
|---|---|
| `.mcp.json` | Claude Code MCP |
| `opencode.json` | OpenCode MCP + native LSP |
| `.codex/config.toml` | Codex MCP (TOML) |
| `.claude/settings.json` | Claude marketplaces, permissions, enabled LSP plugin |
| `CLAUDE.md`, `.github/copilot-instructions.md`, `.github/mcp.json`, `.claude/skills/*`, `.opencode/skills/*` | **Generated symlinks** (gitignored; regenerated by `setup.sh` on every clone) |

---

## Cross-tool support

Shared core + thin per-tool adapters. Same instructions, skills, and MCP across all four:

| Layer | Claude Code | OpenCode | Codex | Copilot CLI |
|---|---|---|---|---|
| Instructions | `CLAUDE.md` → AGENTS.md | `AGENTS.md` | `AGENTS.md` | `AGENTS.md` + symlink |
| Skills | `.claude/skills/` symlink | `.opencode/skills/` symlink | `.agents/skills/` native | Agent Skills |
| MCP | `.mcp.json` | `opencode.json` | `.codex/config.toml` | `.github/mcp.json` symlink |
| LSP | `jdtls` plugin | native `lsp` | own search | native / VS Code |

Per-tool one-time auth and the full rationale are in `docs/BLUEPRINT.md` §13.

## Repo layout

```
workspace-folio/
├── AGENTS.md              ← canonical instructions (CLAUDE.md symlinks to it)
├── WORKSPACE.md           ← repo registry + relationships + Jira keys
├── repos.txt              ← repo list setup.sh clones
├── setup.sh · ws-status.sh
├── scripts/posttest.sh    ← shared opt-in test gate
├── .agents/skills/        ← canonical skills (all tools)
├── .claude/{settings.json,rules/}
├── .mcp.json · opencode.json · .codex/config.toml
├── docs/{eureka-platform-context.md,BLUEPRINT.md}
├── folio-eureka-plugins/  ← Claude plugin marketplace (hook + command)
└── <cloned repos…>        ← gitignored; added by setup.sh
```

> In the canonical design these are **two repos** (`folio-eureka-workspace` +
> `folio-eureka-plugins`). They're bundled here for delivery; `folio-eureka-plugins/`
> can be extracted to its own repo and pointed at via `.claude/settings.json`.

## Token efficiency

Lean root instructions (`AGENTS.md` ~60 lines), 4 curated MCP servers (not 10),
path-scoped rules that load only when relevant, deep context referenced on demand, and an
opt-in (not always-on) test hook. See `docs/BLUEPRINT.md` §10.

## Trackers

One Jira project per repo — `APPPOCTOOL`, `MGRAPPS`, `MGRTENANT`, `MGRENTITLE`, `MODSCHED`,
`MODROLESKC`, `MODUSERSKC`, `MODLOGINKC`, `MODSIDECAR`, `KONG`, `KEYCLOAK` — plus
platform-wide `EUREKA`. Confluence: `FOLIJET`, `REL`.
