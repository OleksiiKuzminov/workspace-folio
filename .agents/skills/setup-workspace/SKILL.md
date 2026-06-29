---
name: setup-workspace
description: Set up the FOLIO Eureka workspace for a developer, cloning only the specific repos they want to work with. Use when onboarding a new developer, or when someone wants to (re)select which Eureka repos are checked out in their workspace.
---

# Set up the workspace for a developer (with a chosen subset of repos)

Goal: get a developer a working multi-tool workspace containing **only the repos they
asked for**, not the full set. Selection is persisted to a gitignored `repos.local.txt`
that `setup.sh` prefers over the shared `repos.txt`, so it's personal and repeatable.

## 1. Confirm you're in the workspace root
The current directory must be the `folio-eureka-workspace` bootstrap repo — it has
`setup.sh` and `repos.txt`. If not:
- `git rev-parse --show-toplevel` to locate it, or
- tell the developer to `git clone https://github.com/folio-org/folio-eureka-workspace`
  and run this skill from inside it.

## 2. Get the repo selection
Read the catalog from `repos.txt` and present it grouped (see `WORKSPACE.md`):
- **Foundation:** applications-poc-tools (shared auth/integration/test code)
- **Managers:** mgr-applications, mgr-tenants, mgr-tenant-entitlements
- **Application modules:** mod-roles-keycloak, mod-users-keycloak, mod-login-keycloak, mod-scheduler
- **Platform/gateway:** folio-module-sidecar, folio-kong, folio-keycloak

Then determine the selection:
- If the developer already named the repos, use those names verbatim.
- Otherwise ask which they want. Any `folio-org` repo name is valid — they are not
  limited to the curated list (e.g. they can add another `mod-*`).
- Pull in obvious neighbors only if the developer agrees: entitlements work usually wants
  `mgr-applications` + `mgr-tenants` too (see the relationships in `WORKSPACE.md`). Suggest,
  don't impose.

## 3. Write the personal selection
Write the chosen repo names, one per line, to `repos.local.txt` at the workspace root.
This file is gitignored (personal) and **overrides** `repos.txt` for `setup.sh`.

```
# repos.local.txt — <developer>'s working set (gitignored)
mgr-tenant-entitlements
mgr-applications
mgr-tenants
```

## 4. Run the bootstrap
Run `./setup.sh`. It will:
- detect `repos.local.txt` and clone only those repos (idempotent — safe to re-run),
- wire the cross-tool symlinks (CLAUDE.md, .github/*, .claude/skills, .opencode/skills),
- install the `jdtls` Java language server and (for Claude) the team plugin.

If the developer uses only OpenCode/Codex/Copilot, `setup.sh` still works — Claude-specific
steps are skipped automatically.

## 5. Verify and hand off
- `./ws-status.sh` → confirm the selected repos are cloned and on the expected branch.
- Remind them of the one-time, per-tool auth (personal, never committed):
  - Claude: start `claude`, then `/mcp` (Atlassian + GitHub)
  - OpenCode / Codex / Copilot: see `docs/BLUEPRINT.md` §13.

## Changing the selection later
Re-run this skill (or edit `repos.local.txt`) and run `./setup.sh` again. Removing a repo
from the file does **not** delete an already-cloned directory — tell the developer to delete
it manually if they want it gone. Deleting `repos.local.txt` falls back to the full
`repos.txt` set.
