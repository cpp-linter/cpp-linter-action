# Switch the checkout in $env:REPO_ROOT from commit $env:FROM to commit $env:TO.
#
# On pull_request events actions/checkout provides the merge commit
# (refs/pull/N/merge), but GitHub numbers the changed lines, comments and
# suggestions as in the pull request's head commit. When the base branch
# changed the same file, those are different lines. So cpp-linter runs on the
# head commit, and the merge commit is checked out again afterwards.
#
# Nothing is forced: git refuses to switch over conflicting local changes.
# Any other checkout (e.g. the workflow set `ref`) is left alone.

# The credential helper is only asked when the checkout kept no credentials
# (`persist-credentials: false`) and the repository is private. git runs it
# with its own sh, which reads the variables.
$helper = '!f() { test $1 = get && echo username=x-access-token && echo password=$GITHUB_TOKEN; }; f'
$config = @('-c', 'safe.directory=*', '-c', "credential.$env:GITHUB_SERVER_URL.helper=$helper")
$env:GIT_TERMINAL_PROMPT = '0'
$env:GCM_INTERACTIVE = 'Never'

if (-not (Test-Path $env:REPO_ROOT)) {
    exit 0
}
Set-Location $env:REPO_ROOT
# A missing git would stop the script, and the action with it.
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Write-Output "::warning title=Checkout failed::git is not installed, so the workspace is left as is. $env:ON_FAILURE"
    exit 0
}
$head = git @config rev-parse HEAD
if ($LASTEXITCODE -ne 0) {
    Write-Output "::warning title=Checkout failed::git could not read the checked out commit, so the workspace is left as is. $env:ON_FAILURE"
    exit 0
}
if ($head -ne $env:FROM) {
    Write-Output "The checked out commit is not $env:FROM, so it is left as is"
    exit 0
}
# Do not download Git LFS files if the checkout did not (`lfs: false`).
$lfs = git @config rev-parse --git-path lfs/objects
if (-not (Get-ChildItem $lfs -Recurse -File -ErrorAction SilentlyContinue)) {
    $env:GIT_LFS_SKIP_SMUDGE = '1'
}
# The default shallow clone only holds the merge commit. Fetch the other
# commit only when it is missing: --depth would truncate a full clone.
git @config cat-file -e $env:TO 2> $null
if ($LASTEXITCODE -ne 0) {
    git @config fetch --quiet --no-tags --depth=1 origin $env:TO
}
# Not the exit status of `git checkout`: it is the one of a post-checkout hook.
$reason = git @config checkout --quiet --detach $env:TO 2>&1
if ((git @config rev-parse HEAD) -eq $env:TO) {
    Write-Output "Checked out $env:TO"
    "switched=true" >> $env:GITHUB_OUTPUT
} else {
    Write-Output "::warning title=Checkout failed::Could not check out $env:TO, so the workspace stays on $env:FROM. $env:ON_FAILURE $(($reason | Out-String) -replace '\s+', ' ')"
}
exit 0
