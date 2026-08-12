#!/bin/bash
# Import the Developer ID certificate into a throwaway keychain on the runner.
# Skips successfully when the signing secrets are absent, so releases ship
# ad-hoc signed until the cert lands; sets GLOAM_SIGN=1 for sign-and-notarize.sh.
set -euo pipefail

main() {
  if [ -z "${MACOS_CERT_P12:-}" ]; then
    echo "MACOS_CERT_P12 not set; shipping ad-hoc signed artifacts"
    return 0
  fi
  local keychain="$RUNNER_TEMP/gloam-signing.keychain-db"
  local pass
  pass="$(openssl rand -hex 16)"
  security create-keychain -p "$pass" "$keychain"
  security set-keychain-settings -lut 900 "$keychain"
  security unlock-keychain -p "$pass" "$keychain"
  printf '%s' "$MACOS_CERT_P12" | openssl base64 -d -A >"$RUNNER_TEMP/cert.p12"
  security import "$RUNNER_TEMP/cert.p12" -k "$keychain" \
    -P "$MACOS_CERT_PASSWORD" -T /usr/bin/codesign
  security set-key-partition-list -S apple-tool:,apple: -s -k "$pass" "$keychain" >/dev/null
  security list-keychains -d user -s "$keychain" login.keychain-db
  rm -f "$RUNNER_TEMP/cert.p12"
  echo "GLOAM_SIGN=1" >>"$GITHUB_ENV"
}

main "$@"
