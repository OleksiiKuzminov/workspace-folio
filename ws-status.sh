#!/usr/bin/env bash
set -euo pipefail
# Show the current branch (and dirty state) of every cloned module repo.
# The workspace does NOT manage branches — this is just visibility.

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

printf '%-32s %-28s %s\n' "REPO" "BRANCH" "STATE"
printf '%-32s %-28s %s\n' "----" "------" "-----"

while read -r repo; do
  [[ -z "$repo" || "$repo" == \#* ]] && continue
  if [[ -d "$ROOT/$repo/.git" ]]; then
    branch="$(git -C "$ROOT/$repo" rev-parse --abbrev-ref HEAD 2>/dev/null || echo '?')"
    if [[ -n "$(git -C "$ROOT/$repo" status --porcelain 2>/dev/null)" ]]; then
      state="dirty"
    else
      state="clean"
    fi
    printf '%-32s %-28s %s\n' "$repo" "$branch" "$state"
  else
    printf '%-32s %-28s %s\n' "$repo" "-" "not cloned"
  fi
done < "$ROOT/repos.txt"
