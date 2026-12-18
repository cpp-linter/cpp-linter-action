#!/usr/bin/env bash
# Commit the fixes in the patch written by cpp-linter and push them to $BRANCH.
#
# The action only runs this for a branch or a pull request from this
# repository (see action.yml), so there is no fork or tag to check here.
set -uo pipefail

# Only commit on the commit that the destination branch points at: the
# pull request head (see checkout-pr-head.sh), or else the commit that
# triggered the workflow. Otherwise the push would add whatever else was
# checked out to the branch.
current="$(git rev-parse HEAD)"
if [ "$current" != "$EXPECTED_HEAD" ]; then
  echo "::warning title=Auto-fix skipped::HEAD is $current, not $EXPECTED_HEAD, so no fix commit was made. auto-fix runs on \`push\` and \`pull_request\` events; see https://cpp-linter.github.io/cpp-linter-action/permissions/#auto-fix"
  exit 0
fi

# A file that an earlier step staged would go into the fix commit too.
if ! git diff --cached --quiet; then
  echo "::warning title=Auto-fix skipped::Files were already staged before the fixes, so no fix commit was made to keep them out of it."
  exit 0
fi
# --index stages exactly the files in the patch, so nothing else that an
# earlier step changed goes into the commit.
if ! git apply --index "$FIX_PATCH_PATH"; then
  echo "::warning title=Auto-fix skipped::The fixes could not be applied to the checked out files, so no fix commit was made."
  exit 0
fi
# .gitattributes rules (LF/CRLF) can normalize a fixed file back to its
# committed content.
if git diff --cached --quiet; then
  echo "No changes to commit"
  exit 0
fi
echo "Committing the fixes in:"
git diff --cached --name-only | sed 's/^/  /'
if ! git -c "user.name=$GIT_USER" -c "user.email=$GIT_EMAIL" commit --quiet -m "$COMMIT_MSG"; then
  echo "::warning title=Auto-fix skipped::git commit failed (a commit hook may have rejected it), so nothing was pushed."
  exit 0
fi
if reason="$(git push origin "HEAD:refs/heads/$BRANCH" 2>&1)"; then
  echo "Auto-fix commit pushed to $BRANCH"
else
  echo "::warning title=Auto-fix push failed::$(echo "$reason" | tr '\n' ' ') The token used by actions/checkout needs \`contents: write\` and branch protection must allow the push; see https://cpp-linter.github.io/cpp-linter-action/permissions/#auto-fix"
fi
exit 0
