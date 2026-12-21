# Required Tools

v3 runs the `cpp-linter` binary from the [cpp-linter-rs releases][cpp-linter-rs-releases],
checked against the SHA-256 pinned in this action. It needs no Python, and nothing is added to the
PATH environment variable. The action's steps run in `bash`, or in `pwsh` on Windows.

## In a container

Linux jobs that use a [`container`][gh-container-syntax] need `bash`, `tar`, and `curl` or `wget`
in the image to install cpp-linter. Pull requests and [`auto-fix`](inputs-outputs.md#auto-fix) also
need `git`, installed before `actions/checkout`, so that the action can
[check out the pull request's head commit](permissions.md#pull-request-checkout).
Images such as `ubuntu` and `debian` have no `curl` or `wget`, and `alpine` has no `bash`:

```shell
apt-get update && apt-get install -y curl ca-certificates git  # ubuntu, debian
apk add bash curl git                                           # alpine
```

clang-tidy also needs the headers that the code includes. For the C++ standard library, install
a compiler, for example the `g++` package.

## Where clang tools come from

The `version` input is resolved on every runner by trying these sources in order
(whichever succeeds first):

1. A `clang-format`/`clang-tidy` already installed on the runner whose version satisfies `version`.
2. A version that cpp-linter downloaded earlier and kept in its cache.
3. PyPI packages [clang-tidy][clang-tidy-wheel] and/or [clang-format][clang-format-wheel]
4. Static binaries that we build ourselves; see the [cpp-linter/clang-tools-static-binaries] project.

The action never installs anything with the system's package manager.

[cpp-linter-rs-releases]: https://github.com/cpp-linter/cpp-linter-rs/releases
[cpp-linter/clang-tools-static-binaries]: https://github.com/cpp-linter/clang-tools-static-binaries
[gh-container-syntax]: https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax#jobsjob_idcontainer
[clang-tidy-wheel]: https://pypi.org/project/clang-tidy
[clang-format-wheel]: https://pypi.org/project/clang-format
