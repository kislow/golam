#!/bin/bash
# Developer ID sign and notarize Gloam.app in place. No-op without GLOAM_SIGN=1
# (set by import-signing-cert.sh), so ad-hoc builds pass straight through.
set -euo pipefail

app="app/Gloam/DerivedData/Build/Products/Release/Gloam.app"
identity="Developer ID Application"

sign() {
  codesign --force --options runtime --timestamp --sign "$identity" \
    "$app/Contents/PlugIns/Gloam Extension.appex"
  codesign --force --options runtime --timestamp --sign "$identity" "$app"
}

notarize() {
  local zip="$RUNNER_TEMP/gloam-notarize.zip"
  ditto -c -k --keepParent "$app" "$zip"
  xcrun notarytool submit "$zip" --apple-id "$APPLE_ID" \
    --team-id "$APPLE_TEAM_ID" --password "$APPLE_APP_PASSWORD" --wait
  xcrun stapler staple "$app"
}

main() {
  if [ "${GLOAM_SIGN:-}" != "1" ]; then
    echo "no signing cert; keeping ad-hoc signature"
    return 0
  fi
  sign
  notarize
}

main "$@"
