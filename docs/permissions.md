# Token Permissions

This is an exhaustive list of required permissions organized by features.

!!! info "Important"
    The action uses the job's own token, so the job needs the permissions listed here.
    Set the `GITHUB_TOKEN` environment variable only to use another token, such as an
    [App token](#github-app-token). v3.0.0 fails on pull requests without it.

    See also [Authenticating with the `GITHUB_TOKEN`](https://docs.github.com/en/actions/reference/authentication-in-a-workflow)

## File Changes

When using [`files-changed-only`](inputs-outputs.md#files-changed-only) or
[`lines-changed-only`](inputs-outputs.md#lines-changed-only) to get the list
of file changes for a CI event, the following permissions are needed:

=== "`#!yaml on: push`"

    For [push events](https://docs.github.com/en/actions/using-workflows/events-that-trigger-workflows#push)

    ```yaml
        permissions:
          contents: read # (1)!
    ```

    1. This permission is also needed to download files if the repository is not
       checked out before running cpp-linter.

=== "`#!yaml on: pull_request`"

    For [pull_request events](https://docs.github.com/en/actions/using-workflows/events-that-trigger-workflows#pull_request)

    ```yaml
        permissions:
          contents: read # (1)!
          pull-requests: read # (2)!
    ```

    1. For pull requests, this permission is only needed to download files if
       the repository is not checked out before running cpp-linter.
    2. Specifying `#!yaml write` is also sufficient as that is required for

        * posting [thread comments](#thread-comments) on pull requests
        * posting [pull request reviews](#pull-request-reviews)

### Pull request checkout

On `pull_request` events `actions/checkout` provides the merge commit
(`refs/pull/N/merge`), where a changed line can have another number than in the pull
request. So the action checks out the pull request's head commit, runs cpp-linter,
and checks out the merge commit again for the steps that follow. The head commit stays
checked out with [`auto-fix`](#auto-fix) and with
[`sarif-file`](inputs-outputs.md#sarif-file).

In a private repository with `persist-credentials: false` in `actions/checkout`, the
action fetches the head commit with the job's token, or with the `GITHUB_TOKEN` environment
variable if it is set. The token needs `contents: read`. If the checkout fails, or git refuses it because of local changes,
cpp-linter checks the merge commit and the log shows a warning.

If the workflow generates files for clang-tidy, such as the compilation
[`database`](inputs-outputs.md#database), generate them from the head commit too. Otherwise a
pull request that is behind its base branch can fail with "file not found" errors:

```yaml
- uses: actions/checkout@v7
  with:
    ref: ${{ github.event.pull_request.head.sha }}
```

## Thread Comments

The [`thread-comments`](inputs-outputs.md#thread-comments) feature requires the following permissions:

=== "`#!yaml on: push`"

    For [push events](https://docs.github.com/en/actions/using-workflows/events-that-trigger-workflows#push)

    ```yaml
        permissions:
          contents: write # (1)!
    ```

    1. needed to fetch existing comments and to post or update a commit comment.
       This also allows us to delete an outdated comment if needed.

=== "`#!yaml on: pull_request`"

    For [pull_request events](https://docs.github.com/en/actions/using-workflows/events-that-trigger-workflows#pull_request)

    ```yaml
        permissions:
          pull-requests: write
    ```

## Pull Request Reviews

The [`pr-review`](inputs-outputs.md#pr-review) and [`passive-reviews`](inputs-outputs.md#passive-reviews) features require the following permissions:

```yaml
    permissions:
      pull-requests: write
```

## Pull requests from forks

GitHub gives a pull request from a fork a read-only `GITHUB_TOKEN`, whatever the
`permissions` of the workflow say, unless a private or internal repository turns on
**Send write tokens to workflows from pull requests**. File annotations, the step summary
and the outputs still work. [`thread-comments`](inputs-outputs.md#thread-comments) and the
pull request reviews are never posted for them, and the log shows
`PR is from a different remote`.

To comment on those pull requests too, split the work into two workflows: one lints with
the read-only token and uploads the comment as an artifact, the other runs on
`workflow_run` with `pull-requests: write` and posts it. See the
[PR comments from forks](examples/index.md) recipe.

!!! warning "Do not lint pull requests in `pull_request_target`"

    `pull_request_target` runs with a write token and the repository's secrets. If that
    workflow checks out the pull request's code and builds it, for example to create a
    compilation database with CMake, code from the pull request runs with that token.
    Lint in `pull_request`, and post the comment from `workflow_run`.

    From December 2, 2026, GitHub
    [blocks `pull_request_target` by default](https://github.blog/changelog/2026-11-02-pull_request_target-blocked-by-default-december-2/)
    in public repositories: such workflows do not run unless an Actions policy allows the
    event. A workflow that posts cpp-linter comments that way stops commenting on that date.
    The recipe above does not use `pull_request_target`.

## Auto-fix

The [`auto-fix`](inputs-outputs.md#auto-fix) feature requires `contents: write` permission
in addition to any other permissions needed for other features:

```yaml
    permissions:
      contents: write # (1)!
```

1. Needed by the token used in `actions/checkout` to commit and push the
   formatted changes back to the branch.

!!! info "The pull request head stays checked out"

    A fix committed on the merge commit would carry that merge into the pull
    request, so on `pull_request` events it is committed on the pull request's
    [head commit](#pull-request-checkout). Steps that run after the action see
    that commit plus the auto-fix commit. If git refuses the checkout because
    of local changes, auto-fix is skipped with a warning.

!!! warning "Limits"

    Commits pushed with the default `GITHUB_TOKEN` do not start new workflow
    runs, so CI does not re-check the auto-fix commit. To change that, push
    with a [GitHub App token](#github-app-token) or a personal access token
    that has `contents: write`. Do not add `[skip ci]` or any other
    [skip instruction](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/skip-workflow-runs)
    to [`auto-fix-commit-msg`](./inputs-outputs.md#auto-fix-commit-msg): the
    auto-fix commit becomes the head of the pull request, so its required
    checks skipped for `push` or `pull_request` events would stay
    pending and may cause a gap in quality control.

    Pull requests from forks are skipped with a warning: `GITHUB_TOKEN` cannot
    push to the fork's branch, and fork pull requests receive no secrets, so an
    App token or PAT is not available there either. They are skipped on
    `pull_request_target` as well, where the token could push, but only to this
    repository.

    On events that carry no pull request (`issue_comment`, `workflow_run`,
    `schedule`, `workflow_dispatch`), the fix is pushed to the branch the
    workflow runs for, which is usually the default branch. So it is only
    committed when the checked out commit is the one that triggered the
    workflow (`GITHUB_SHA`). If the workflow checked out another commit, for
    example a pull request's head, auto-fix is skipped with a warning.
    Otherwise that pull request's commits would land on the default branch.

## GitHub App token

A token minted from a GitHub App you own replaces the default `GITHUB_TOKEN`
for every feature on this page. Pushes made with it start workflow runs, and
comments and reviews are posted under the App's name instead of
`github-actions[bot]`.

1. [Register a GitHub App](https://docs.github.com/en/apps/creating-github-apps/registering-a-github-app/registering-a-github-app)
   with the repository permissions **Contents: Read and write** and
   **Pull requests: Read and write**, then install it on the repository.
2. Store the App ID as a repository variable and the private key as a secret.
3. Mint the token at the start of the job and pass it to both `actions/checkout`
   and cpp-linter:

```yaml
    steps:
      - uses: actions/create-github-app-token@v3
        id: app-token
        with:
          app-id: ${{ vars.CPP_LINTER_APP_ID }}
          private-key: ${{ secrets.CPP_LINTER_APP_PRIVATE_KEY }}
      - uses: actions/checkout@v7
        with:
          token: ${{ steps.app-token.outputs.token }} # (1)!
      - uses: cpp-linter/cpp-linter-action@v3
        env:
          GITHUB_TOKEN: ${{ steps.app-token.outputs.token }} # (2)!
        with:
          style: 'file'
          auto-fix: 'true'
```

1. The auto-fix commit is pushed with this token, so the push triggers your
   other workflows.
2. Thread comments and pull request reviews are posted with this token.

The job's `permissions` block only applies to `GITHUB_TOKEN`; the App token's
permissions come from the App's settings.
