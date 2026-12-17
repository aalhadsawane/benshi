#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

# Build the release app bundle, create the distributable zip, and print its
# SHA-256. Used for GitHub Releases and for updating the Homebrew cask.
#
# Usage:
#   ./scripts/package.sh            # release build
#   ./scripts/package.sh release
#
# The local bundle is ad-hoc signed with the hardened runtime (see
# scripts/bundle.sh). It is intentionally not notarized; the Homebrew cask
# caveats and README explain the one-time first-launch approval.

CONFIG="${1:-release}"
./scripts/bundle.sh "$CONFIG"

APP="dist/Benshi.app"
ZIP="dist/Benshi.zip"
rm -f "$ZIP"
/usr/bin/ditto -c -k --keepParent --sequesterRsrc "$APP" "$ZIP"

VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Contents/Info.plist")"
SHA="$(shasum -a 256 "$ZIP" | awk '{print $1}')"

echo ""
echo "Packaged Benshi $VERSION"
echo "  Zip:    $ZIP"
echo "  SHA256: $SHA"
echo ""
echo "Next steps for a release:"
echo "  1. Commit and push, then: gh release create v$VERSION \"$ZIP\" --title \"Benshi v$VERSION\" --notes \"…\""
echo "  2. Update Casks/benshi.rb in aalhadsawane/homebrew-benshi with version \"$VERSION\" and sha256 \"$SHA\"."
