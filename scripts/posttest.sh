#!/usr/bin/env bash
set -euo pipefail
#
# Shared post-edit test gate, called by each tool's own hook (Claude PostToolUse,
# OpenCode plugin hook, Codex [hooks], Copilot hooks). Single source of truth so the
# build/test command lives in ONE place.
#
# OFF BY DEFAULT. Running a build on every edit is the opposite of token/time-efficient
# for agentic work, so this no-ops unless the developer opts in:
#   export EUREKA_TEST_HOOK=1
# When on, it runs a FAST unit-only check (no integration suite, no checkstyle) on the
# repo that owns the edited file — matching the workspace's single-test convention. Run
# the full suite / a single IT class deliberately instead (see .claude/rules/spring-modules.md).
#
# Contract: each tool's hook passes the edited file path as $1 (the thin wrapper extracts
# it from the tool payload).

[[ "${EUREKA_TEST_HOOK:-0}" == "1" ]] || exit 0   # opt-in only

TARGET_PATH="${1:-}"
[[ -z "$TARGET_PATH" ]] && exit 0

# Resolve the repo root that owns the edited file.
repo_root="$(git -C "$(dirname "$TARGET_PATH")" rev-parse --show-toplevel 2>/dev/null || true)"
[[ -z "$repo_root" ]] && exit 0     # not inside a git repo — don't block

# Only gate JVM source edits. folio-kong / folio-keycloak are Docker/config builds with no
# unit-test gate, so they fall through.
case "$TARGET_PATH" in
  *"/src/main/"*) ;;
  *) exit 0 ;;
esac

# Pick a FAST unit-test command. Override per repo with .workspace-test-cmd or $EUREKA_TEST_CMD.
if [[ -f "$repo_root/.workspace-test-cmd" ]]; then
  TEST_CMD="$(cat "$repo_root/.workspace-test-cmd")"
elif [[ -n "${EUREKA_TEST_CMD:-}" ]]; then
  TEST_CMD="$EUREKA_TEST_CMD"
elif [[ -x "$repo_root/gradlew" ]]; then
  TEST_CMD="./gradlew test -x checkstyleMain -x checkstyleTest"
elif [[ -f "$repo_root/pom.xml" ]]; then
  TEST_CMD="mvn -q -o surefire:test -Dcheckstyle.skip -DskipITs"
else
  exit 0   # unknown project — don't block
fi

echo "[posttest] $repo_root :: $TEST_CMD" >&2
( cd "$repo_root" && eval "$TEST_CMD" )
