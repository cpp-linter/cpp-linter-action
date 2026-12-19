# On pull_request events actions/checkout provides the merge commit
# (refs/pull/N/merge), detached. A fix committed on top of it would carry
# that merge into the PR branch, so format the head commit instead.
# Nothing is forced: git refuses to switch over conflicting local changes.
# Any other checkout (e.g. the workflow set `ref`) is left alone.

if ((git rev-parse HEAD) -ne $env:GITHUB_SHA) {
    exit 0
}
Write-Output "Checking out pull request head $env:PR_HEAD_SHA for auto-fix"
# The default shallow clone only holds the merge commit. Fetch the head
# commit only when it is missing: --depth would truncate a full clone.
git cat-file -e $env:PR_HEAD_SHA 2> $null
if ($LASTEXITCODE -ne 0) {
    git fetch origin --depth=1 $env:PR_HEAD_SHA
}
$reason = git checkout --detach $env:PR_HEAD_SHA 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Output "::warning title=Auto-fix checkout failed::Could not check out the pull request head ($env:PR_HEAD_SHA): $(($reason | Out-String) -replace '\s+', ' ')"
}
exit 0
