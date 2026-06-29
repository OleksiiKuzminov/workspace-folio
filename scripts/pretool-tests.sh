#!/usr/bin/env bash
set -euo pipefail
#
# Shared test-gate logic, called by each tool's own hook (Claude PreToolUse,
# OpenCode plugin hook, Codex [hooks], Copilot hooks). Single source of truth
# so the build/test command lives in ONE place.
#
# Contract: each tool's hook passes the path being edited as $1 (or via the
# tool's payload, which the thin wrapper extracts). This script decides whether
# the edit touches a risk path and, if so, runs that repo's tests.
#
# IMPORTANT: set BUILD_TEST_CMD per repo. FOLIO modules vary between Maven and
# Gradle — confirm `mvn verify` vs `./gradlew check` before relying on this gate.

TARGET_PATH="${1:-}"
[[ -z "$TARGET_PATH" ]] && exit 0   # nothing to gate

# Resolve the repo root that owns the edited file.
repo_root="$(git -C "$(dirname "$TARGET_PATH")" rev-parse --show-toplevel 2>/dev/null || true)"
[[ -z "$repo_root" ]] && exit 0     # not inside a git repo — don't block

# Only gate risk paths (src/main of the JVM modules). folio-kong / folio-keycloak are
# Docker/config builds with no unit-test gate, so they fall through. Tune as needed.
case "$TARGET_PATH" in
  *"/src/main/"*) ;;
  *) exit 0 ;;
esac

# Pick the build tool. Override per repo by exporting BUILD_TEST_CMD, or by
# dropping a `.workspace-test-cmd` file containing the command at the repo root.
if [[ -f "$repo_root/.workspace-test-cmd" ]]; then
  BUILD_TEST_CMD="$(cat "$repo_root/.workspace-test-cmd")"
elif [[ -n "${BUILD_TEST_CMD:-}" ]]; then
  : # use the exported value
elif [[ -x "$repo_root/gradlew" ]]; then
  BUILD_TEST_CMD="./gradlew check"
elif [[ -f "$repo_root/pom.xml" ]]; then
  BUILD_TEST_CMD="mvn -q verify"
else
  exit 0   # unknown project — don't block the edit
fi

echo "[pretool-tests] $repo_root :: $BUILD_TEST_CMD" >&2
( cd "$repo_root" && eval "$BUILD_TEST_CMD" )
