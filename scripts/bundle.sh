#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

CONFIG="${1:-release}"
swift build -c "$CONFIG"
BIN="$(swift build -c "$CONFIG" --show-bin-path)/Benshi"

APP="dist/Benshi.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/Benshi"
cp Resources/Info.plist "$APP/Contents/Info.plist"

# Sign ad-hoc with the hardened runtime and a designated requirement that
# pins only the bundle identifier. The requirement stays the same across
# rebuilds, so the Screen Recording TCC grant survives them. Replace with a
# Developer ID identity + notarization (and App Sandbox) before distributing.
codesign --force --sign - \
    --options runtime \
    --identifier com.aalhadsawane.benshi \
    -r='designated => identifier "com.aalhadsawane.benshi"' \
    "$APP"

echo "Built $APP"
