# Commit the fixes in the patch written by cpp-linter and push them to $env:BRANCH.
#
# The action only runs this for a branch or a pull request from this
# repository (see action.yml), so there is no fork or tag to check here.

# Only commit on the commit that the destination branch points at: the
# pull request head (see checkout-pr-head.ps1), or else the commit that
# triggered the workflow. Otherwise the push would add whatever else was
# checked out to the branch.
$current = git rev-parse HEAD
if ($current -ne $env:EXPECTED_HEAD) {
    Write-Output "::warning title=Auto-fix skipped::HEAD is $current, not $env:EXPECTED_HEAD, so no fix commit was made. auto-fix runs on ``push`` and ``pull_request`` events; see https://cpp-linter.github.io/cpp-linter-action/permissions/#auto-fix"
    exit 0
}

# A file that an earlier step staged would go into the fix commit too.
git diff --cached --quiet
if ($LASTEXITCODE -ne 0) {
    Write-Output "::warning title=Auto-fix skipped::Files were already staged before the fixes, so no fix commit was made to keep them out of it."
    exit 0
}
# --index stages exactly the files in the patch, so nothing else that an
# earlier step changed goes into the commit.
git apply --index $env:FIX_PATCH_PATH
if ($LASTEXITCODE -ne 0) {
    Write-Output "::warning title=Auto-fix skipped::The fixes could not be applied to the checked out files, so no fix commit was made."
    exit 0
}
# .gitattributes rules (LF/CRLF) can normalize a fixed file back to its
# committed content.
git diff --cached --quiet
if ($LASTEXITCODE -eq 0) {
    Write-Output "No changes to commit"
    exit 0
}
Write-Output "Committing the fixes in:"
git diff --cached --name-only | ForEach-Object { "  $_" }
git -c "user.name=$env:GIT_USER" -c "user.email=$env:GIT_EMAIL" commit --quiet -m $env:COMMIT_MSG
if ($LASTEXITCODE -ne 0) {
    Write-Output "::warning title=Auto-fix skipped::git commit failed (a commit hook may have rejected it), so nothing was pushed."
    exit 0
}
$reason = git push origin "HEAD:refs/heads/$env:BRANCH" 2>&1
if ($LASTEXITCODE -eq 0) {
    Write-Output "Auto-fix commit pushed to $env:BRANCH"
} else {
    Write-Output "::warning title=Auto-fix push failed::$(($reason | Out-String) -replace '\s+', ' ') The token used by actions/checkout needs ``contents: write`` and branch protection must allow the push; see https://cpp-linter.github.io/cpp-linter-action/permissions/#auto-fix"
}
exit 0
