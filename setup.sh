#!/usr/bin/env bash
set -euo pipefail

# Hard requirement: git (clone + symlinks). Everything else is tool/step-specific and only
# warned about — so a developer who uses ONLY OpenCode/Codex/Copilot can still run this.
command -v git >/dev/null || { echo "Missing prerequisite: git"; exit 1; }
command -v java >/dev/null 2>&1 || echo "  (note: 'java' not on PATH — needed for the jdtls LSP)"
# Local runs of folio-kong / folio-keycloak need Docker/Rancher Desktop with dockerd enabled.

ORG="https://github.com/folio-org"
ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"   # run everything from the workspace root, regardless of where this was invoked

# Repo selection: a personal `repos.local.txt` (gitignored), if present, OVERRIDES the
# curated `repos.txt` — so a developer can clone only the repos they work with. The
# `setup-workspace` skill writes this file; you can also edit it by hand. Any folio-org
# repo name is valid, not just the curated list.
REPO_LIST="$ROOT/repos.txt"
if [[ -f "$ROOT/repos.local.txt" ]]; then
  REPO_LIST="$ROOT/repos.local.txt"
  echo "==> Using personal repo selection: repos.local.txt"
fi

echo "==> Cloning selected Eureka repos (idempotent)…"
while read -r repo; do
  [[ -z "$repo" || "$repo" == \#* ]] && continue
  if [[ -d "$ROOT/$repo/.git" ]]; then
    echo "  - $repo already present, pulling"
    git -C "$ROOT/$repo" pull --ff-only || echo "    (skip: local changes)"
  else
    echo "  - cloning $repo"
    git -C "$ROOT" clone "$ORG/$repo.git"
  fi
done < "$REPO_LIST"

if command -v claude >/dev/null 2>&1; then
  echo "==> Claude Code detected — registering marketplaces + installing the team plugin…"
  # The eureka-toolkit marketplace is bundled in THIS repo (folio-eureka-plugins/), not a
  # separate GitHub repo — register it from the local path so it installs on clone.
  claude plugin marketplace add "$ROOT/folio-eureka-plugins" || true
  claude plugin install eureka-toolkit@folio-eureka || true
  claude plugin marketplace add Piebald-AI/claude-code-lsps || true   # jdtls LSP plugin (Claude only)
else
  echo "==> Claude Code not found — skipping its plugins (other tools read the committed config below)."
fi

# ---- Optional: Superpowers methodology plugin (OFF by default) ----
# Heavy, opinionated dev methodology (brainstorm -> plan -> TDD -> review). Dogfood it
# personally first (you + 1-2 devs), then decide team-wide. Keep it SEPARATE from eureka-toolkit.
#   Enable per-developer:      INSTALL_SUPERPOWERS=1 ./setup.sh
#   Make it the team default:  change the default below from 0 to 1.
INSTALL_SUPERPOWERS="${INSTALL_SUPERPOWERS:-0}"
if [[ "$INSTALL_SUPERPOWERS" == "1" ]] && command -v claude >/dev/null 2>&1; then
  echo "==> Installing Superpowers (optional methodology layer)…"
  # Prefer Anthropic's verified marketplace (more stable for a baseline); fall back to the
  # community marketplace (obra/superpowers-marketplace) if the official one isn't registered.
  if ! claude plugin install superpowers@claude-plugins-official 2>/dev/null; then
    claude plugin marketplace add obra/superpowers-marketplace || true
    claude plugin install superpowers@superpowers-marketplace || true
  fi
  # Optional: keep team machines quiet — add `export SUPERPOWERS_DISABLE_TELEMETRY=1` to your shell profile.
  # No worktrees: Superpowers' using-git-worktrees skill asks consent before creating one —
  # decline to work in place (there is no config flag). AGENTS.md records this as the default.
fi

echo "==> Installing the Java language server for LSP (jdtls)…"
# jdtls (Eclipse JDT, Java): needs Java 21+ and JAVA_HOME set. The `jdtls` launcher
# must end up on PATH; the install method varies by OS.
if ! command -v jdtls >/dev/null 2>&1; then
  if command -v brew >/dev/null 2>&1; then
    brew install jdtls
  else
    echo "  ! jdtls not found — install it manually (launcher must be on PATH):"
    echo "    https://github.com/Piebald-AI/claude-code-lsps   (see 'Java (jdtls)')"
  fi
fi
# (Claude's LSP marketplace registration is handled in the Claude Code block above.)

echo "==> Wiring cross-tool files (symlinks = same content, different names)…"
ln -sf AGENTS.md CLAUDE.md                                   # Claude reads CLAUDE.md
mkdir -p .github
ln -sf ../AGENTS.md .github/copilot-instructions.md          # Copilot PR-review feature
ln -sf ../.mcp.json .github/mcp.json                         # Copilot CLI: identical JSON format
# Skills: symlink each canonical skill folder into Claude's + OpenCode's dirs (per-folder
# avoids Claude Code polluting the shared dir with .system/). Codex reads .agents/skills/ natively.
mkdir -p .claude/skills .opencode/skills
shopt -s nullglob
for s in .agents/skills/*/; do          # no-op until you author skills (nullglob avoids a literal "*")
  name="$(basename "$s")"
  ln -sfn "../../.agents/skills/$name" ".claude/skills/$name"
  ln -sfn "../../.agents/skills/$name" ".opencode/skills/$name"
done
shopt -u nullglob
# Windows note: symlinks need Developer Mode/admin or `git config core.symlinks true`;
# otherwise replace the `ln -s` lines above with `cp` (re-copy on update).
# Per-tool MCP configs (.mcp.json, opencode.json, .codex/config.toml, .github/mcp.json) are
# committed, so they load on clone. See section 13 of the blueprint for per-tool one-time OAuth.

cat <<'EOF'

==> Done. One-time, per-developer steps remain (personal credentials — never committed):
  - Claude Code:  start `claude` here, then `/mcp` to log in (Atlassian + GitHub)
  - Other tools:  OpenCode / Codex / Copilot each authenticate once — see docs/BLUEPRINT.md §13

Tips:
  - ./ws-status.sh         → see which branch each repo is on
  - /context               → see how much context each MCP server / plugin is consuming
  - claude --debug         → confirm the jdtls LSP server initialized
  - jdtls needs JAVA_HOME on a Java 21+ JDK, and `jdtls` on your PATH
EOF
