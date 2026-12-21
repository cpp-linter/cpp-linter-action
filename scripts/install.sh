#!/usr/bin/env bash
# Install the cpp-linter release binary for this runner (Linux and macOS).
#
# The version and the SHA-256 of every binary are pinned in cpp-linter.sha256.
# The binary goes to $RUNNER_TEMP/cpp-linter-action/bin/<version>.
set -euo pipefail

sums="$GITHUB_ACTION_PATH/cpp-linter.sha256"
version="$(sed -n 's/^# cpp-linter \([^ ]*\).*/\1/p' "$sums")"
dest="$RUNNER_TEMP/cpp-linter-action/bin/$version"
exe="$dest/cpp-linter"

if [ ! -x "$exe" ]; then
  case "$RUNNER_OS-$RUNNER_ARCH" in
    Linux-X64) target=x86_64-unknown-linux-musl ;;
    Linux-ARM64) target=aarch64-unknown-linux-musl ;;
    macOS-X64) target=x86_64-apple-darwin ;;
    macOS-ARM64) target=aarch64-apple-darwin ;;
    *)
      echo "::error title=Unsupported runner::cpp-linter has no binary for $RUNNER_OS on $RUNNER_ARCH"
      exit 1
      ;;
  esac
  asset="cpp-linter-$target.tar.gz"
  url="https://github.com/cpp-linter/cpp-linter-rs/releases/download/cpp-linter/v$version/$asset"
  echo "Downloading $url"
  tmp="$(mktemp -d)"
  # Container images such as ubuntu and debian ship without curl; the v2
  # docs told container users to install wget, so accept either.
  if command -v curl > /dev/null; then
    curl -fsSL --retry 3 -o "$tmp/$asset" "$url"
  elif command -v wget > /dev/null; then
    wget -q --tries=3 -O "$tmp/$asset" "$url"
  else
    echo "::error title=curl or wget required::Install curl or wget to download cpp-linter, for example with \`apt-get install -y curl ca-certificates\` in a container job."
    exit 1
  fi

  expected="$(awk -v name="$asset" '$2 == name { print $1 }' "$sums")"
  if command -v sha256sum > /dev/null; then
    actual="$(sha256sum "$tmp/$asset" | cut -d ' ' -f 1)"
  else
    actual="$(shasum -a 256 "$tmp/$asset" | cut -d ' ' -f 1)"
  fi
  if [ -z "$expected" ] || [ "$actual" != "$expected" ]; then
    echo "::error title=Checksum mismatch::$asset has SHA-256 $actual, expected ${expected:-none}"
    exit 1
  fi

  mkdir -p "$dest"
  tar -xzf "$tmp/$asset" -C "$dest" cpp-linter
  rm -rf "$tmp"
fi

"$exe" version
# The cache directory must exist, or actions/cache/save warns when cpp-linter
# downloaded nothing (the clang tools were already installed).
mkdir -p "$CPP_LINTER_CACHE"
# A cache key cannot contain commas, which a version requirement can.
clang_version="${CLANG_VERSION:-}"
# The downloaded tools depend on the libc, so a container job must not restore
# the tools of a job on another distribution.
distro=""
if [ -r /etc/os-release ]; then
  distro="$(. /etc/os-release && echo "-${ID:-linux}-${VERSION_ID:-rolling}")"
fi
{
  echo "bin=$exe"
  echo "version=$version"
  echo "cache-key=cpp-linter-action-tools_$RUNNER_OS-$RUNNER_ARCH${distro}_${version}_clang-${clang_version//,/;}"
} >> "$GITHUB_OUTPUT"
