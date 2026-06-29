# folio-eureka-workspace

A **one-command, shareable, multi-tool AI coding workspace** for the FOLIO Eureka
multi-repo backend. Clone this bootstrap repo, run `./setup.sh`, and use **Claude Code,
OpenCode, Codex, or GitHub Copilot** against every Eureka module with the same
instructions, skills, and MCP servers.

This directory is a **bootstrap workspace, not a code repo**. `setup.sh` clones each
Eureka module into it as a gitignored subdirectory; agents walk *up* to this root for
workspace-wide context while each module stays a normal, separately-cloned repo.

## Quick start

```bash
git clone https://github.com/OleksiiKuzminov/workspace-folio
cd workspace-folio
./setup.sh           # clones all module repos + wires symlinks + installs tooling
claude               # (or opencode / codex / copilot) — start from the workspace root
/mcp                 # one-time: OAuth into Atlassian + GitHub
```

One command plus one per-tool login. The committed configs and the symlinks `setup.sh`
generates load automatically.

## The core idea

The instruction file is the anchor. **`AGENTS.md` is the cross-tool standard** that Codex,
OpenCode, and Copilot read natively; Claude Code reads `CLAUDE.md`, so `setup.sh` makes
`CLAUDE.md` a symlink to `AGENTS.md` — one source of truth.

## What's here

| Path | Purpose |
|---|---|
| `AGENTS.md` | Canonical root instructions (Claude reads it via the `CLAUDE.md` symlink) |
| `WORKSPACE.md` | Repo registry + relationships ("what talks to what") |
| `setup.sh` | One-command bootstrap: clone-all, symlinks, per-tool installs |
| `repos.txt` | Module repo list `setup.sh` reads |
| `ws-status.sh` | Per-repo branch/dirty status (workspace doesn't manage branches) |
| `scripts/posttest.sh` | Shared post-edit test gate (opt-in via `EUREKA_TEST_HOOK=1`); each tool's hook calls this |
| `.agents/skills/` | Canonical skills (single source for all four tools) |
| `.mcp.json` / `opencode.json` / `.codex/config.toml` | Per-tool MCP config (no secrets) |
| `.claude/settings.json` | Marketplaces, permissions, LSP plugins (committed) |
| `.claude/rules/` | Path-scoped stack conventions (load by file path) |
| `docs/eureka-platform-context.md` | Deep architecture reference (read on demand) |
| `docs/BLUEPRINT.md` | The full design rationale, all 13 sections |
| `folio-eureka-plugins/` | Claude Code plugin marketplace (hooks + slash commands) |

> In the canonical design these are **two repos** (`folio-eureka-workspace` +
> `folio-eureka-plugins`). They're bundled here for delivery; `folio-eureka-plugins/`
> can be extracted to its own repo and referenced via the marketplace entry in
> `.claude/settings.json`.

## Cross-tool support

Same instructions, skills, and MCP across Claude Code, OpenCode, Codex, and Copilot —
shared core + thin per-tool adapters. See `docs/BLUEPRINT.md` §13 for the compatibility
map and per-tool one-time auth.

## Token efficiency

Lean root instructions, 4 curated MCP servers, path-scoped rules, deep context referenced
on demand. See `docs/BLUEPRINT.md` §10.
