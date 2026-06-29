#!/usr/bin/env bash
set -euo pipefail
#
# Thin Claude Code PostToolUse wrapper. Claude passes the tool payload as JSON on
# stdin; we extract the edited file path and delegate to the workspace's shared
# gate (scripts/posttest.sh) so OpenCode/Codex/Copilot hooks reuse the SAME
# logic instead of each re-implementing it.
#
# Off by default — the shared script no-ops unless EUREKA_TEST_HOOK=1 is exported.
# Resolves the shared script relative to the workspace root (the dir Claude runs
# in). Falls back to a no-op if it can't be found, so a missing workspace never
# blocks an edit.

payload="$(cat || true)"

# Pull .tool_input.file_path from the JSON payload. Prefer jq; degrade gracefully.
if command -v jq >/dev/null 2>&1; then
  file_path="$(printf '%s' "$payload" | jq -r '.tool_input.file_path // empty')"
else
  file_path="$(printf '%s' "$payload" | grep -o '"file_path"[[:space:]]*:[[:space:]]*"[^"]*"' | head -n1 | sed 's/.*"file_path"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/')"
fi

[[ -z "${file_path:-}" ]] && exit 0

shared="${CLAUDE_PROJECT_DIR:-$PWD}/scripts/posttest.sh"
[[ -x "$shared" ]] || exit 0

exec "$shared" "$file_path"
