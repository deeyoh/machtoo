#!/usr/bin/env bash
set -euo pipefail

: "${GH_TOKEN:?GH_TOKEN must be set}"

version="${1:?Usage: update_homebrew_release.sh VERSION CHECKSUM_FILE}"
checksum_file="${2:?Missing checksum file}"

if [[ ! "$version" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-(0|[1-9][0-9]*|[0-9]*[A-Za-z-][0-9A-Za-z-]*)(\.(0|[1-9][0-9]*|[0-9]*[A-Za-z-][0-9A-Za-z-]*))*)?$ ]]; then
  echo "Invalid release version: $version" >&2
  exit 1
fi

# Keep all prereleases in the alpha channel, separate from stable releases.
cask="machtoo"
conflicting_cask="machtoo-alpha"
if [[ "$version" == *-* ]]; then
  cask="machtoo-alpha"
  conflicting_cask="machtoo"
fi
cask_file="Casks/$cask.rb"

test -f "$checksum_file"
if [[ "$(wc -l < "$checksum_file" | tr -d '[:space:]')" != 1 ]]; then
  echo "Expected exactly one checksum line" >&2
  exit 1
fi

read -r sha filename < "$checksum_file"
[[ "$sha" =~ ^[a-f0-9]{64}$ ]]
[[ "$filename" == "machtoo-v$version.zip" ]]

# The caller must verify the published archive against this checksum first.
tap="deeyoh/homebrew-tap"
branch="release/machtoo-$version"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

# Keep Git authentication configuration isolated to this process and its children.
export GIT_CONFIG_GLOBAL="$work/gitconfig"
export GIT_CONFIG_NOSYSTEM=1
gh auth setup-git
gh repo clone "$tap" "$work/tap"
cd "$work/tap"

base="$(gh repo view "$tap" --json defaultBranchRef --jq '.defaultBranchRef.name')"
[[ -n "$base" && "$base" != null ]]
git switch -c "$branch" "origin/$base"

mkdir -p Casks
cat > "$cask_file" <<EOF
cask "$cask" do
  version "$version"
  sha256 "$sha"

  url "https://github.com/deeyoh/machtoo/releases/download/v#{version}/machtoo-v#{version}.zip"
  name "machtoo"
  desc "Native macOS application"
  homepage "https://github.com/deeyoh/machtoo"

  conflicts_with cask: "$conflicting_cask"
  depends_on macos: ">= :tahoe"

  app "machtoo.app"

  caveats <<~EOS
    machtoo is ad-hoc signed and is not notarized by Apple.
    macOS may block its first launch. After attempting to open it,
    check System Settings > Privacy & Security for an Open Anyway option.
    Only approve the application if you trust its source.
  EOS
end
EOF

git config user.name "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
git add "$cask_file"

if git diff --cached --quiet; then
  echo "The default branch already contains $cask $version"
  exit 0
fi

git commit -m "$cask $version"

# Retry only automation-owned branches, protecting concurrent remote changes.
# A failed remote lookup must fail rather than be treated as a missing branch.
remote_ref="$(git ls-remote --heads origin "refs/heads/$branch")"
expected=""
if [[ -n "$remote_ref" ]]; then
  expected="${remote_ref%%$'\t'*}"
fi

git push \
  "--force-with-lease=refs/heads/$branch:$expected" \
  origin "HEAD:refs/heads/$branch"

existing="$(
  gh pr list \
    --repo "$tap" \
    --head "$branch" \
    --base "$base" \
    --state open \
    --json number \
    --jq '.[0].number // empty'
)"

if [[ -n "$existing" ]]; then
  echo "Updated existing PR #$existing"
else
  gh pr create \
    --repo "$tap" \
    --head "$branch" \
    --base "$base" \
    --title "$cask $version" \
    --body "Updates $cask to $version using the verified GitHub Release archive. The application is ad-hoc signed and not notarized."
fi
