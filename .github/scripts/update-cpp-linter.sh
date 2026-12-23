#!/usr/bin/env bash
# Pin the newest stable cpp-linter release in cpp-linter.sha256.
# Only .github/workflows/update-cpp-linter.yml runs this, not the action.
set -euo pipefail
cd "$(dirname "$0")/../.."

sums=cpp-linter.sha256
url=https://github.com/cpp-linter/cpp-linter-rs/releases
tmp="$(mktemp -d)"

# Skip the other packages of cpp-linter-rs (their tags have other prefixes) and
# pre-releases; an old one is not marked as such, so the tag must match too.
gh api 'repos/cpp-linter/cpp-linter-rs/releases?per_page=100' --jq '
  [.[] | select((.tag_name | test("^cpp-linter/v[0-9.]+$")) and (.draft or .prerelease | not))]
  | max_by(.tag_name | ltrimstr("cpp-linter/v") | split(".") | map(tonumber))' > "$tmp/release.json"
tag="$(jq -r .tag_name "$tmp/release.json")"
version="${tag#cpp-linter/v}"

if grep -q "^# cpp-linter $version " "$sums"; then
  echo "cpp-linter $version is already pinned"
  exit 0
fi

echo "# cpp-linter $version ($url/tag/$tag)" > "$tmp/$sums"
while read -r _ asset; do
  digest="$(jq -r --arg name "$asset" '.assets[] | select(.name == $name) | .digest // empty' "$tmp/release.json")"
  if [ -z "$digest" ]; then
    echo "::error::$tag has no $asset; if it is still being uploaded, run this again later"
    exit 1
  fi
  echo "${digest#sha256:}  $asset" >> "$tmp/$sums"
  curl -fsSL --retry 3 -o "$tmp/$asset" "$url/download/$tag/$asset"
done < <(grep -v '^#' "$sums")

# The downloads must match the checksums that GitHub lists.
(cd "$tmp" && sha256sum --check --strict <(grep -v '^#' "$sums"))
cp "$tmp/$sums" "$sums"
echo "version=$version" >> "$GITHUB_OUTPUT"
