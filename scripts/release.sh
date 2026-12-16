#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

# Notarized, stapled release build for direct download.
#
# Prerequisites (one-time):
#   1. Apple Developer Program membership and a "Developer ID Application"
#      certificate installed in your login keychain.
#        security find-identity -v -p codesigning
#   2. Store notary credentials in the keychain:
#        xcrun notarytool store-credentials "benshi-notary" \
#          --apple-id "you@example.com" \
#          --team-id "YOUR_TEAM_ID" \
#          --password "app-specific-password"
#      (Create the app-specific password at appleid.apple.com.)
#
# Usage:
#   DEVELOPER_ID="Developer ID Application: Name (TEAMID)" ./scripts/release.sh
#   NOTARY_PROFILE="benshi-notary" ./scripts/release.sh
#
# Cost: Apple Developer Program is 99 USD/year (local pricing may vary).
# Notarization itself has no per-submission fee.

CONFIG="${1:-release}"
DEVELOPER_ID="${DEVELOPER_ID:-${SIGN_IDENTITY:-}}"
NOTARY_PROFILE="${NOTARY_PROFILE:-benshi-notary}"
APP="dist/Benshi.app"
ZIP="dist/Benshi.zip"

if [[ -z "$DEVELOPER_ID" ]]; then
    echo "error: set DEVELOPER_ID to your 'Developer ID Application: ...' identity." >&2
    echo "List installed identities with: security find-identity -v -p codesigning" >&2
    exit 1
fi

if ! security find-identity -v -p codesigning | grep -qF "$DEVELOPER_ID"; then
    echo "error: signing identity not found in keychain: $DEVELOPER_ID" >&2
    echo "List installed identities with: security find-identity -v -p codesigning" >&2
    exit 1
fi

if ! xcrun notarytool history --keychain-profile "$NOTARY_PROFILE" >/dev/null 2>&1; then
    echo "error: notarytool credentials '$NOTARY_PROFILE' are missing or invalid." >&2
    echo "Create them once with: xcrun notarytool store-credentials \"$NOTARY_PROFILE\" --apple-id ... --team-id ... --password ..." >&2
    echo "(Also check your network connection; notarytool history validates the profile.)" >&2
    exit 1
fi

SIGN_IDENTITY="$DEVELOPER_ID" ./scripts/bundle.sh "$CONFIG"

echo "Signing details:"
codesign -dvvv "$APP" 2>&1 | grep -E "Identifier=|Authority=|TeamIdentifier=|flags=" || true

rm -f "$ZIP"
/usr/bin/ditto -c -k --keepParent --sequesterRsrc "$APP" "$ZIP"

echo "Submitting $ZIP for notarization (this usually takes a few minutes)…"
RESULT="$(xcrun notarytool submit "$ZIP" --keychain-profile "$NOTARY_PROFILE" --wait --output-format json)"
echo "$RESULT"

STATUS="$(printf '%s' "$RESULT" | /usr/bin/python3 -c 'import json,sys; print(json.load(sys.stdin).get("status",""))')"
SUBMISSION_ID="$(printf '%s' "$RESULT" | /usr/bin/python3 -c 'import json,sys; print(json.load(sys.stdin).get("id",""))')"

if [[ "$STATUS" != "Accepted" ]]; then
    echo "error: notarization finished with status: ${STATUS:-Unknown}" >&2
    if [[ -n "$SUBMISSION_ID" ]]; then
        echo "Inspect the reasons with:" >&2
        echo "  xcrun notarytool log $SUBMISSION_ID --keychain-profile \"$NOTARY_PROFILE\"" >&2
    fi
    exit 1
fi

echo "Stapling notarization ticket…"
xcrun stapler staple "$APP"
xcrun stapler validate "$APP"

echo "Verifying Gatekeeper and signature…"
spctl -a -vvv -t install "$APP"
codesign --verify --deep --strict --verbose=2 "$APP"

# Re-create the distributable zip after stapling so it carries the ticket.
rm -f "$ZIP"
/usr/bin/ditto -c -k --keepParent --sequesterRsrc "$APP" "$ZIP"

echo "Notarized, stapled and ready to share:"
echo "  App: $APP"
echo "  Zip: $ZIP"
