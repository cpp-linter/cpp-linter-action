<!-- markdownlint-disable MD041 -->

[file-annotations]: https://cpp-linter.github.io/cpp-linter-action/inputs-outputs/#file-annotations
[thread-comments]: https://cpp-linter.github.io/cpp-linter-action/inputs-outputs/#thread-comments
[step-summary]: https://cpp-linter.github.io/cpp-linter-action/inputs-outputs/#step-summary
[pr-review]: https://cpp-linter.github.io/cpp-linter-action/inputs-outputs/#pr-review

[io-doc]: https://cpp-linter.github.io/cpp-linter-action/inputs-outputs
[recipes-doc]: https://cpp-linter.github.io/cpp-linter-action/examples
[migration-doc]: https://cpp-linter.github.io/cpp-linter-action/migration
[permissions-doc]: https://cpp-linter.github.io/cpp-linter-action/permissions
[app-token-doc]: https://cpp-linter.github.io/cpp-linter-action/permissions/#github-app-token
[tools-doc]: https://cpp-linter.github.io/cpp-linter-action/required-tools

[annotations-diff-light]: https://raw.githubusercontent.com/cpp-linter/cpp-linter-action/main/docs/images/annotations-diff-light.png#gh-light-mode-only
[annotations-diff-dark]: https://raw.githubusercontent.com/cpp-linter/cpp-linter-action/main/docs/images/annotations-diff-dark.png#gh-dark-mode-only
[annotations-summary-light]: https://raw.githubusercontent.com/cpp-linter/cpp-linter-action/main/docs/images/annotations-summary-light.png#gh-light-mode-only
[annotations-summary-dark]: https://raw.githubusercontent.com/cpp-linter/cpp-linter-action/main/docs/images/annotations-summary-dark.png#gh-dark-mode-only
[thread-comment-light]: https://raw.githubusercontent.com/cpp-linter/cpp-linter-action/main/docs/images/thread-comment-light.png#gh-light-mode-only
[thread-comment-dark]: https://raw.githubusercontent.com/cpp-linter/cpp-linter-action/main/docs/images/thread-comment-dark.png#gh-dark-mode-only
[step-summary-light]: https://raw.githubusercontent.com/cpp-linter/cpp-linter-action/main/docs/images/step-summary-light.png#gh-light-mode-only
[step-summary-dark]: https://raw.githubusercontent.com/cpp-linter/cpp-linter-action/main/docs/images/step-summary-dark.png#gh-dark-mode-only
[pr-review-light]: https://raw.githubusercontent.com/cpp-linter/cpp-linter-action/main/docs/images/pr-review-light.png#gh-light-mode-only
[pr-review-dark]: https://raw.githubusercontent.com/cpp-linter/cpp-linter-action/main/docs/images/pr-review-dark.png#gh-dark-mode-only

<!--README-start-->

# cpp-linter-action

[![release](https://img.shields.io/github/v/release/cpp-linter/cpp-linter-action?label=release&labelColor=454a63&color=007ec6)](https://github.com/cpp-linter/cpp-linter-action/releases)
[![ci](https://img.shields.io/github/actions/workflow/status/cpp-linter/cpp-linter-action/self-test.yml?branch=main&label=ci&labelColor=454a63)](https://github.com/cpp-linter/cpp-linter-action/actions/workflows/self-test.yml)
[![part of cpp-linter](https://img.shields.io/badge/part%20of-cpp--linter-ffc20a?labelColor=454a63)](https://cpp-linter.github.io/)

A GitHub Action that checks the C and C++ files a pull request changes with clang-format and
clang-tidy, and reports the findings as [`file-annotations`][file-annotations],
[`thread-comments`][thread-comments], a workflow [`step-summary`][step-summary] and pull request
reviews (with [`pr-review`][pr-review]).

[Website](https://cpp-linter.github.io/) ·
[Documentation](https://cpp-linter.github.io/cpp-linter-action/) ·
[Marketplace](https://github.com/marketplace/actions/c-c-linter) ·
[Get started](https://cpp-linter.github.io/getting-started/#on-every-pull-request) ·
[AI coding agents](https://cpp-linter.github.io/ai-coding-agents/) ·
[Discussions](https://github.com/orgs/cpp-linter/discussions)

> [!NOTE]
> v3 runs cpp-linter v2, a rewrite in Rust. Moving from `@v2`? See the
> [migration guide](https://cpp-linter.github.io/cpp-linter-action/migration/).
> `@v2` keeps working and gets bug fixes only.

## Quick start

Save this as `.github/workflows/cpp-linter.yml`:

```yaml
name: cpp-linter
on: pull_request

jobs:
  cpp-linter:
    runs-on: ubuntu-latest
    permissions:
      contents: read
      pull-requests: write
    steps:
      - uses: actions/checkout@v7
      - uses: cpp-linter/cpp-linter-action@v3
        env:
          GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
        with:
          pr-review: true
```

- The action uses your `.clang-format` and `.clang-tidy`, the newest clang tools (`version:
  latest`), and checks only the lines the pull request changes. See
  [Migrating to v3][migration-doc] for every default that changed.
- On pull requests it posts one thread comment and updates it on each push, writes a step
  summary, and adds annotations to the diff view. `pr-review` also posts the fixes as review
  suggestions. The comment and the review need `pull-requests: write`.
- The step fails when any check fails. Set `strict: false` to let it pass, and read the
  `checks-failed` output instead.
- `auto-fix` commits the clang-format and clang-tidy fixes to the branch and needs
  `contents: write`.
- Pull requests from forks get a read-only token: annotations still appear, but the thread
  comment and the review are not posted (the log shows a 403 error). To comment on them anyway,
  see the [PR comments from forks recipe][recipes-doc]. Draft pull requests get no review.

## Usage

For all explanations of our available input parameters and output variables, see our
[Inputs and Outputs document][io-doc].

See also our [example recipes][recipes-doc].

### Post a thread comment

Set `thread-comments` to post the findings as a comment in the pull request thread. With
`update`, the action updates its existing comment instead of posting a new one:

```yaml
      - uses: cpp-linter/cpp-linter-action@v3
        id: linter
        env:
          GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
        with:
          style: 'file'  # Use .clang-format config file
          tidy-checks: '' # Use .clang-tidy config file
          # only 'update' a single comment in a pull request thread.
          # Pull requests from forks get a read-only token, so skip the comment there.
          thread-comments: ${{ github.event.pull_request.head.repo.full_name == github.repository && 'update' }}
```

### Auto-fix clang-format and clang-tidy issues

Set `auto-fix: 'true'` and the action applies the clang-format fixes and the clang-tidy fixes
(from the checks that offer one) and commits the result to the branch. clang-tidy fixes can
change what the code does, so review the commit; set `tidy-checks: '-*'` to commit only
formatting fixes:

```yaml
    steps:
      - uses: actions/checkout@v7
      - uses: cpp-linter/cpp-linter-action@v3
        id: linter
        env:
          GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
        with:
          style: 'file'
          auto-fix: 'true'  # automatically fix format and tidy issues
```

On `pull_request` events `actions/checkout` checks out the merge commit, so the action switches
the workspace to the pull request's head commit before it lints and commits.

> [!TIP]
> Commits pushed with the default `GITHUB_TOKEN` do not start new workflow runs,
> so CI does not re-check the auto-fix commit. To change that, check out and run
> the action with a [GitHub App token][app-token-doc].
>
> Do not add `[skip ci]` or any other [skip instruction][skip-doc] to
> `auto-fix-commit-msg`. The auto-fix commit becomes the head of the pull request,
> so its required checks skipped for `push` or `pull_request` events would stay
> pending and may cause a gap in quality control. A squash merge can also carry
> the instruction into your default branch.
>
> See [our documented permissions][permissions-doc] for the required scopes.

### Use your own GitHub App

Every feature above can run with a token minted from a GitHub App that you own
instead of the default `GITHUB_TOKEN`. Comments and reviews are then posted
under your App's name rather than `github-actions[bot]`, and commits pushed by
`auto-fix` do start new workflow runs. The token is minted inside the job, so
there is no server or webhook handling to host.

See [GitHub App token][app-token-doc] for the setup steps.

## Example

### Annotations

Using [`file-annotations`][file-annotations]:

#### In the pull request's changed files

![clang-tidy annotation][annotations-diff-light]
![clang-tidy annotation][annotations-diff-dark]

#### In the workflow run summary

![annotations in the workflow run summary][annotations-summary-light]
![annotations in the workflow run summary][annotations-summary-dark]

### Thread Comment

Using [`thread-comments`][thread-comments]:

![sample thread-comment][thread-comment-light]
![sample thread-comment][thread-comment-dark]

### Step Summary

Using [`step-summary`][step-summary]:

![step summary][step-summary-light]
![step summary][step-summary-dark]

### Pull Request Review

Using [`pr-review`][pr-review], one review holds the suggestions from both clang-tidy and
clang-format:

![sample pr-review][pr-review-light]
![sample pr-review][pr-review-dark]

## Supported runners

Linux, macOS and Windows runners are supported. On Linux, we only support a Debian-based Linux OS
(like Ubuntu and many others), because we first try to use the `apt` package manager to install
clang tools. Linux workflows that use a specific [`container`][gh-container-syntax] need a few
packages installed first. [Required tools][tools-doc] lists them and the sources each runner
installs the clang tools from.

## Add a badge

Show that your project is linted with cpp-linter by adding this badge to your README:

[![C/C++ lint: cpp-linter](https://img.shields.io/badge/C%2FC%2B%2B%20lint-cpp--linter-ffc20a?labelColor=454a63)](https://github.com/cpp-linter/cpp-linter-action)

```markdown
[![C/C++ lint: cpp-linter](https://img.shields.io/badge/C%2FC%2B%2B%20lint-cpp--linter-ffc20a?labelColor=454a63)](https://github.com/cpp-linter/cpp-linter-action)
```

To also show the result of your own lint runs, add the status badge of the workflow from
[Quick start](#quick-start), replacing `OWNER/REPO` with your repository:

```markdown
[![cpp-linter](https://github.com/OWNER/REPO/actions/workflows/cpp-linter.yml/badge.svg)](https://github.com/OWNER/REPO/actions/workflows/cpp-linter.yml)
```

## Used by

Projects from these organizations run cpp-linter-action on their default branch:

[<img src="https://avatars.githubusercontent.com/u/2232217?s=40&v=4" width="20" height="20" alt=""> AWS](https://github.com/aws) ·
[<img src="https://avatars.githubusercontent.com/u/47359?s=40&v=4" width="20" height="20" alt=""> Apache](https://github.com/apache) ·
[<img src="https://avatars.githubusercontent.com/u/288276?s=40&v=4" width="20" height="20" alt=""> NumPy](https://github.com/numpy) ·
[<img src="https://avatars.githubusercontent.com/u/6210390?s=40&v=4" width="20" height="20" alt=""> Samsung](https://github.com/samsung) ·
[<img src="https://avatars.githubusercontent.com/u/1416818?s=40&v=4" width="20" height="20" alt=""> Bloomberg](https://github.com/bloomberg) ·
[<img src="https://avatars.githubusercontent.com/u/55295994?s=40&v=4" width="20" height="20" alt=""> Qualcomm](https://github.com/qualcomm) ·
[<img src="https://avatars.githubusercontent.com/u/5921419?s=40&v=4" width="20" height="20" alt=""> LLNL](https://github.com/llnl) ·
[<img src="https://avatars.githubusercontent.com/u/107954215?s=40&v=4" width="20" height="20" alt=""> IREE](https://github.com/iree-org) ·
[<img src="https://avatars.githubusercontent.com/u/99483952?s=40&v=4" width="20" height="20" alt=""> OpenFeature](https://github.com/open-feature) ·
[<img src="https://avatars.githubusercontent.com/u/19211038?s=40&v=4" width="20" height="20" alt=""> Nextcloud](https://github.com/nextcloud) ·
[<img src="https://avatars.githubusercontent.com/u/85452089?s=40&v=4" width="20" height="20" alt=""> CachyOS](https://github.com/CachyOS) ·
[<img src="https://avatars.githubusercontent.com/u/58793052?s=40&v=4" width="20" height="20" alt=""> Jupyter Xeus](https://github.com/jupyter-xeus) ·
[<img src="https://avatars.githubusercontent.com/u/60992508?s=40&v=4" width="20" height="20" alt=""> NNStreamer](https://github.com/nnstreamer) ·
[<img src="https://avatars.githubusercontent.com/u/34372050?s=40&v=4" width="20" height="20" alt=""> Zondax](https://github.com/Zondax) ·
[<img src="https://avatars.githubusercontent.com/u/3374594?s=40&v=4" width="20" height="20" alt=""> AppNeta](https://github.com/AppNeta) ·
[<img src="https://avatars.githubusercontent.com/u/6140118?s=40&v=4" width="20" height="20" alt=""> Chocolate Doom](https://github.com/chocolate-doom)

The [showcase](https://cpp-linter.github.io/showcase/) lists more projects that use it.

## Sponsors

cpp-linter is maintained by two volunteers. [Sponsor the project](https://cpp-linter.github.io/sponsor/)
through [GitHub Sponsors](https://github.com/sponsors/cpp-linter) or [Open Collective](https://opencollective.com/cpp-linter). [Silver and Gold sponsors](https://cpp-linter.github.io/sponsor/#sponsor-tiers)
get their logo here.

## Contributing

Read [CONTRIBUTING.md](https://github.com/cpp-linter/cpp-linter-action/blob/main/CONTRIBUTING.md) before you open a pull request, and report bugs or request features in [issues](https://github.com/cpp-linter/cpp-linter-action/issues).

## License

The scripts and documentation in this project are released under the [MIT License](https://github.com/cpp-linter/cpp-linter-action/blob/main/LICENSE)

[gh-container-syntax]: https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax#jobsjob_idcontainer
[skip-doc]: https://docs.github.com/en/actions/how-tos/manage-workflow-runs/skip-workflow-runs

<!--README-end-->
