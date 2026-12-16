#!/usr/bin/env bash
set -euo pipefail

: "${VERSION:?VERSION must be set}"
: "${RUNNER_TEMP:?RUNNER_TEMP must be set}"
: "${GITHUB_RUN_NUMBER:?GITHUB_RUN_NUMBER must be set}"

if [[ ! "$VERSION" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-(0|[1-9][0-9]*|[0-9]*[A-Za-z-][0-9A-Za-z-]*)(\.(0|[1-9][0-9]*|[0-9]*[A-Za-z-][0-9A-Za-z-]*))*)?$ ]]; then
  echo "Invalid release version: $VERSION" >&2
  exit 1
fi

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

project="$root/macos/machtoo/machtoo.xcodeproj"
derived="$(mktemp -d "$RUNNER_TEMP/machtoo-derived.XXXXXX")"
trap 'rm -rf "$derived"' EXIT
archive="machtoo-v$VERSION.zip"
# CFBundleShortVersionString requires a numeric version, even for prereleases.
bundle_version="${VERSION%%-*}"

# Run zig build -Dapprt=none -Doptimize=ReleaseFast before this script.
test -d "$root/macos/MachtooKit.xcframework"
mkdir -p "$root/dist"

# Xcode applies ad-hoc signatures while preserving target entitlements.
xcodebuild \
  -project "$project" \
  -target machtoo \
  -configuration Release \
  -sdk macosx \
  SYMROOT="$derived/Build/Products" \
  OBJROOT="$derived/Build/Intermediates" \
  'ARCHS=arm64 x86_64' \
  ONLY_ACTIVE_ARCH=NO \
  SUPPORTED_PLATFORMS=macosx \
  SDKROOT=macosx \
  MARKETING_VERSION="$bundle_version" \
  CURRENT_PROJECT_VERSION="$GITHUB_RUN_NUMBER" \
  CODE_SIGN_STYLE=Manual \
  CODE_SIGN_IDENTITY=- \
  DEVELOPMENT_TEAM= \
  CODE_SIGNING_ALLOWED=YES \
  CODE_SIGNING_REQUIRED=YES \
  build

app="$derived/Build/Products/Release/machtoo.app"
test -d "$app"

actual_version="$(
  /usr/libexec/PlistBuddy \
    -c 'Print :CFBundleShortVersionString' \
    "$app/Contents/Info.plist"
)"
if [[ "$actual_version" != "$bundle_version" ]]; then
  echo "Expected bundle version $bundle_version, got $actual_version" >&2
  exit 1
fi

lipo "$app/Contents/MacOS/machtoo" -verify_arch arm64 x86_64

# Verify code integrity, not Gatekeeper trust: this app is not notarized.
codesign --verify --deep --strict --verbose=2 "$app"
codesign --display --verbose=2 "$app"

rm -f "$root/dist/$archive" "$root/dist/$archive.sha256"
ditto -c -k --sequesterRsrc --keepParent "$app" "$root/dist/$archive"

(
  cd "$root/dist"
  shasum -a 256 "$archive" > "$archive.sha256"
)

printf 'Created dist/%s\nCreated dist/%s.sha256\n' "$archive" "$archive"
