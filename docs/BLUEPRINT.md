# Multi-Tool AI Coding Workspace Blueprint — FOLIO Eureka (multi-repo)

> Audience: Eureka Java team lead. Goal: one-command, shareable workspace across all Eureka repos, usable from **Claude Code, OpenCode, Codex, or GitHub Copilot** with the same instructions, skills, and MCP — high answer quality, minimal token waste.
> Plan tier: individual Pro/Max, **no org admin** — so distribution is script + committed config, not admin auto-push.
> Verified against official docs (Claude Code, OpenCode, OpenAI Codex, GitHub Copilot CLI) and the AGENTS.md standard, June 2026. Sections 1–12 cover the Claude Code core; **section 13 adds the other three tools.**

This file is the design rationale for the scaffolding in this repo. The actual files
(`AGENTS.md`, `setup.sh`, `.mcp.json`, `.claude/`, `.agents/skills/`, `folio-eureka-plugins/`,
etc.) implement what's described below.

---

## The core idea

The instruction file is the anchor. **`AGENTS.md` is the cross-tool standard** that Codex, OpenCode, and Copilot read natively; Claude Code reads `CLAUDE.md`, so we make `CLAUDE.md` a symlink to `AGENTS.md` and keep one source of truth (section 13 covers the full cross-tool wiring).

Each tool also works on **one directory at a time** — native multi-repo sessions aren't shipped yet. The proven workaround is a **bootstrap (meta) repo** that sits *above* your module repos as the workspace root; agents walk *up* the directory tree at session start, so the bootstrap repo carries workspace-wide context while each module stays a normal, separately-cloned repo.

You create **two repos**:

1. **`folio-eureka-workspace`** — the bootstrap repo teammates clone. Holds canonical instructions (`AGENTS.md`), skills (`.agents/skills/`), docs, per-tool MCP/config files, and the one-command `setup.sh` that clones every module, wires the symlinks, and installs tooling. Module repos are cloned *into* it as gitignored subdirectories.
2. **`folio-eureka-plugins`** — a Claude Code plugin *marketplace* (a git repo with a manifest) bundling the team's hooks and slash commands. (Skill *content* lives in `.agents/skills/` so every tool shares it; the marketplace carries the Claude-specific extras.)

"One-click" for a teammate = `git clone … && cd … && ./setup.sh`, then a single per-tool OAuth login. Committed configs and symlinks load automatically; the script handles cloning, symlinks, and installs.

---

## 1. Workspace repo layout

See the repo tree itself — `AGENTS.md`, `CLAUDE.md` (symlink), `WORKSPACE.md`, `setup.sh`,
`repos.txt`, `ws-status.sh`, `scripts/pretool-tests.sh`, `.agents/skills/`, `.mcp.json`,
`opencode.json`, `.codex/config.toml`, `.github/` (symlinks), `.claude/` (settings + rules +
skills symlinks), `.opencode/skills/`, `docs/`, `.gitignore`, and the cloned module dirs.

`.gitignore` ignores the cloned module dirs and the generated cross-tool symlinks (a committed
symlink checks out as a broken plain-text file on Windows when `core.symlinks` is off).

## 2. `setup.sh` — the one command

`setup.sh` clones every module in `repos.txt` (idempotent), registers Claude marketplaces and
installs the team plugin when Claude is present, optionally installs Superpowers
(`INSTALL_SUPERPOWERS=1`, off by default), installs the `jdtls` Java language server, and
wires the cross-tool symlinks. Hard requirement: `git`. `java` is warned-about, not
required — a developer using only OpenCode/Codex/Copilot can still run it.

## 3. `.mcp.json` — curated, committed, no secrets

Four coding-relevant servers only (every server's tool definitions cost context):

- **atlassian** — Jira (MGRAPPS / MGRTENANT / MGRENTITLE / EUREKA) + Confluence (FOLIJET, REL). OAuth via `/mcp`.
- **github** — PR review/creation, issue and code search across `folio-org`. OAuth via `/mcp`.
- **context7** — up-to-date, version-specific docs for Spring Boot, Quarkus, Keycloak, Kong, Liquibase.
- **deepwiki** — fast architecture Q&A on `folio-org` repos you have *not* cloned into the session.

Deliberately excluded (not coding tools, would inflate every session): Gmail, Google Drive,
Microsoft 365, Todoist, Mermaid, TomTom. No secrets committed; OAuth servers log in via `/mcp`.
Header-token servers, if ever added, use `${ENV_VAR}` interpolation — never inline values.

## 4. `.claude/settings.json` — shared behavior

- `extraKnownMarketplaces` auto-registers the plugin marketplaces on clone (registering only
  makes plugins discoverable — no token cost).
- **Superpowers is opt-in** — registered for convenience, installed only with
  `INSTALL_SUPERPOWERS=1`. Prefer Anthropic's verified marketplace for a baseline; keep it
  separate from `eureka-toolkit`.
- `enableAllProjectMcpServers: true` auto-trusts the reviewed `.mcp.json` — gate changes to that
  file behind code review.
- **Confirm your build tool** (Maven vs Gradle) per repo; keep the matching `allow` line.
- **LSP** (`jdtls`) enabled for everyone on clone; `setup.sh` installs the binary. The selected
  repos are all Java or Docker/config, so no Go LSP. A dev can opt out locally without touching
  the committed file.

## 5. Root instructions — `AGENTS.md` (canonical), `CLAUDE.md` symlinks to it

Lean (~50–150 lines): only facts the agent needs in *every* session. Deep/stack-specific content
goes to `.claude/rules/` (path-scoped) and `docs/` (referenced on demand). Written as `AGENTS.md`
(cross-tool standard) with `CLAUDE.md → AGENTS.md`. Let **auto memory** accumulate build quirks
instead of hand-growing the file.

## 6. `.claude/rules/` — path-scoped detail

`spring-modules.md`, `quarkus-sidecar.md`, `platform-infra.md` (folio-kong / folio-keycloak) —
each with `globs` frontmatter so it loads only when a matching file is in play.

## 7. Per-repo `AGENTS.md`

Tiny — stack, commands, neighbors — committed in each module as `AGENTS.md` with a
`CLAUDE.md → AGENTS.md` symlink. (Lives in each module repo, not here.)

## 8. `folio-eureka-plugins` — Claude-specific hooks + commands

A marketplace (git repo + manifest). Carries only the Claude-specific bits that don't port: a
`PreToolUse` test hook (thin wrapper over the shared `scripts/pretool-tests.sh`) and slash
commands. **Skill content lives in `.agents/skills/`, not here** — that's what keeps all four
tools in sync. Version `plugin.json` with semver.

## 9. Teammate onboarding

`git clone … && cd … && ./setup.sh && claude && /mcp`. One command plus one login.

## 10. Token-efficiency checklist

Lean root instructions; curated 4-server `.mcp.json`; keep Tool Search on; monitor `/context`;
per-repo/per-task sessions; `/clear` between tasks; subagents for context-heavy exploration; let
auto memory capture learnings; use Superpowers selectively if enabled.

## 11. Ownership + rollout

DRI is the Java lead. Require review for `.mcp.json`, `.claude/settings.json`, and risk-zone
rules. Phased rollout over ~3 weeks (dogfood → plugins + skills → full team).

## 12. Known limits / caveats

No native multi-repo session yet; `enableAllProjectMcpServers` is a trust decision; hosted MCP
servers expose many tools (watch `/context`); build tool unverified (confirm Maven vs Gradle);
`jdtls` is heavy and third-party (evaluate `tweakcc` per machine).

## 13. Cross-tool support — OpenCode, Codex, GitHub Copilot

Shared core + thin per-tool adapters: instructions and skills are single-sourced and symlinked;
MCP is single-logical but needs one file per tool because the formats differ; LSP/plugins/hooks
stay per-tool but reuse the same binaries and skill content.

### What each tool reads

| Layer | Claude Code | OpenCode | Codex | Copilot CLI |
|---|---|---|---|---|
| **Instructions** | `CLAUDE.md` (symlink → AGENTS.md) | `AGENTS.md` native (+CLAUDE.md fallback) | `AGENTS.md` native | `AGENTS.md` + `.github/copilot-instructions.md` (symlink) |
| **Skills** | `.claude/skills/` (symlink → .agents/skills) | `.opencode/skills/` (symlink) | `.agents/skills/` native | Agent Skills (symlink-discoverable) |
| **MCP** | `.mcp.json` | `opencode.json` → `mcp` | `.codex/config.toml` → `[mcp_servers]` | `.github/mcp.json` (symlink → .mcp.json) |
| **LSP** | Piebald `jdtls` plugin | native `lsp` block | no user LSP config | native LSP / VS Code Java pack |
| **Plugins / hooks** | marketplace + `settings.json` hooks | `.opencode/plugins/` | `codex plugin marketplace` + hooks | plugins + hooks |
| **Superpowers** | per-tool install | per-tool install | per-tool install | per-tool install |

### Symlinks (generated by `setup.sh`, gitignored)

```
CLAUDE.md                       → AGENTS.md
.github/copilot-instructions.md → ../AGENTS.md
.github/mcp.json                → ../.mcp.json
.claude/skills/<skill>          → ../../.agents/skills/<skill>   # per-folder
.opencode/skills/<skill>        → ../../.agents/skills/<skill>
```

Codex needs no skill symlink — it scans `.agents/skills/` from cwd up to the repo root and follows
symlinks.

### One-time auth per developer

- **Claude:** `/mcp` → Atlassian + GitHub.
- **OpenCode:** authenticates on first 401; tokens in `~/.local/share/opencode/`.
- **Codex:** `codex mcp login atlassian` (and `github`).
- **Copilot:** `/login` (GitHub MCP built-in); symlinked `.github/mcp.json` adds the rest.

### Cross-tool caveats

- **Windows symlinks** need Developer Mode/admin or `git config core.symlinks true`; fallback is
  `cp` (lose single-source) or a one-line `CLAUDE.md` containing `@AGENTS.md`.
- **`.system/` pollution:** symlink *individual skill folders*, not the whole dir.
- **MCP stays three files** (JSON-flat vs JSON-block vs TOML). For 4 servers, keep in sync by
  review; generate from one source if it grows.
- **Trust gates:** project-scoped MCP loads only after each tool's workspace-trust prompt.
- **Fast-moving:** re-verify per-tool docs before a team-wide rollout.

---

### Sources
- Claude Code — memory (CLAUDE.md, auto memory, rules): https://code.claude.com/docs/en/memory
- Claude Code — MCP: https://code.claude.com/docs/en/mcp
- Claude Code — plugin marketplaces: https://code.claude.com/docs/en/plugin-marketplaces
- Claude Code — plugins reference: https://code.claude.com/docs/en/plugins-reference
- Piebald-AI/claude-code-lsps: https://github.com/Piebald-AI/claude-code-lsps
- AGENTS.md standard: https://agents.md
- OpenCode docs: https://opencode.ai/docs/config/
- OpenAI Codex docs: https://developers.openai.com/codex/mcp and https://developers.openai.com/codex/skills
- GitHub Copilot CLI MCP: https://docs.github.com/en/copilot/how-tos/copilot-cli/customize-copilot/add-mcp-servers
