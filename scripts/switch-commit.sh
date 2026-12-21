#!/usr/bin/env bash
# Switch the checkout in $REPO_ROOT from commit $FROM to commit $TO.
#
# On pull_request events actions/checkout provides the merge commit
# (refs/pull/N/merge), but GitHub numbers the changed lines, comments and
# suggestions as in the pull request's head commit. When the base branch
# changed the same file, those are different lines. So cpp-linter runs on the
# head commit, and the merge commit is checked out again afterwards.
#
# Nothing is forced: git refuses to switch over conflicting local changes.
# Any other checkout (e.g. the workflow set `ref`) is left alone.
set -uo pipefail

# safe.directory: actions/checkout only trusts the workspace for itself, so in
# a container job git refuses it here ("dubious ownership").
# The credential helper is only asked when the checkout kept no credentials
# (`persist-credentials: false`) and the repository is private.
git() {
  # shellcheck disable=SC2016 # git runs the helper, which reads the variables
  command git -c safe.directory='*' \
    -c "credential.$GITHUB_SERVER_URL.helper="'!f() { test $1 = get && echo username=x-access-token && echo password=$GITHUB_TOKEN; }; f' \
    "$@"
}
export GIT_TERMINAL_PROMPT=0

cd "$REPO_ROOT" || exit 0
if [ "$(git rev-parse HEAD)" != "$FROM" ]; then
  echo "The checked out commit is not $FROM, so it is left as is"
  exit 0
fi
# Do not download Git LFS files if the checkout did not (`lfs: false`).
if [ -z "$(find "$(git rev-parse --git-path lfs/objects)" -type f 2> /dev/null)" ]; then
  export GIT_LFS_SKIP_SMUDGE=1
fi
# The default shallow clone only holds the merge commit. Fetch the other
# commit only when it is missing: --depth would truncate a full clone.
if ! git cat-file -e "$TO" 2> /dev/null; then
  git fetch --quiet --no-tags --depth=1 origin "$TO"
fi
if reason="$(git checkout --quiet --detach "$TO" 2>&1)"; then
  echo "Checked out $TO"
  echo "switched=true" >> "$GITHUB_OUTPUT"
else
  echo "::warning title=Checkout failed::Could not check out $TO, so the workspace stays on $FROM. $ON_FAILURE $(echo "$reason" | tr '\n' ' ')"
fi
exit 0
