#!/usr/bin/env bash
# On pull_request events actions/checkout provides the merge commit
# (refs/pull/N/merge), detached. A fix committed on top of it would carry
# that merge into the PR branch, so format the head commit instead.
# Nothing is forced: git refuses to switch over conflicting local changes.
# Any other checkout (e.g. the workflow set `ref`) is left alone.
set -uo pipefail

if [ "$(git rev-parse HEAD)" != "$GITHUB_SHA" ]; then
  exit 0
fi
echo "Checking out pull request head $PR_HEAD_SHA for auto-fix"
# The default shallow clone only holds the merge commit. Fetch the head
# commit only when it is missing: --depth would truncate a full clone.
if ! git cat-file -e "$PR_HEAD_SHA" 2> /dev/null; then
  git fetch origin --depth=1 "$PR_HEAD_SHA"
fi
if ! reason="$(git checkout --detach "$PR_HEAD_SHA" 2>&1)"; then
  echo "::warning title=Auto-fix checkout failed::Could not check out the pull request head ($PR_HEAD_SHA): $(echo "$reason" | tr '\n' ' ')"
fi
exit 0
