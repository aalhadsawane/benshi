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

IDENTITY="${SIGN_IDENTITY:-${DEVELOPER_ID:-}}"

if [[ -n "$IDENTITY" ]]; then
    # Developer ID build for notarization / distribution. The hardened runtime
    # is required by notarization and --timestamp keeps the signature valid
    # after the certificate expires.
    codesign --force --timestamp --options runtime \
        --sign "$IDENTITY" \
        --identifier com.aalhadsawane.benshi \
        "$APP"
else
    # Local development build: ad-hoc with the hardened runtime and a
    # designated requirement that pins only the bundle identifier. The
    # requirement stays the same across rebuilds, so the Screen Recording TCC
    # grant survives them.
    codesign --force --sign - \
        --options runtime \
        --identifier com.aalhadsawane.benshi \
        -r='designated => identifier "com.aalhadsawane.benshi"' \
        "$APP"
fi

echo "Built $APP"
