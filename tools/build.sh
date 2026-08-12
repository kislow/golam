#!/bin/bash
# One command: engine -> icons -> Gloam rebrand -> wrapper -> /Applications.
# Usage: ./build.sh [--no-install]  (CI: skip the /Applications install step)
# GLOAM_VERSION=x.y.z overrides the app's MARKETING_VERSION (release stamping).
# Temporary-extension testing loads build/gloam directly (Safari > Developer).
# Ad-hoc signed: Safari needs Settings > Developer > "Allow unsigned extensions".
# Swap CODE_SIGN_IDENTITY for a "Developer ID Application" cert once one is provisioned.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
resources="$root/app/Gloam/Gloam Extension/Resources"
venv="$root/tools/.venv"
engine_tag="${DARKREADER_TAG:-v4.9.129}"

ensure_venv() {
  if [ ! -x "$venv/bin/python" ]; then
    python3 -m venv "$venv"
    "$venv/bin/pip" install -q Pillow
  fi
}

gen_icons() {
  "$venv/bin/python" "$root/tools/gen_appicon.py"
  "$venv/bin/python" "$root/tools/gen_toolbar_icons.py"
}

build_engine() {
  if [ ! -d "$root/darkreader" ]; then
    git clone --depth 1 --branch "$engine_tag" \
      https://github.com/darkreader/darkreader.git "$root/darkreader"
  fi
  cd "$root/darkreader"
  [ -d node_modules ] || npm ci
  npm run build
}

sync_extension() {
  "$root/tools/rebrand.sh"
  rsync -a --delete --exclude Info.plist "$root/build/gloam/" "$resources/"
}

build_app() {
  cd "$root/app/Gloam"
  xcodebuild -project Gloam.xcodeproj -scheme Gloam -configuration Release \
    CODE_SIGN_IDENTITY=- -derivedDataPath ./DerivedData \
    ${GLOAM_VERSION:+MARKETING_VERSION="$GLOAM_VERSION"} build
}

install_app() {
  osascript -e 'quit app "Gloam"' 2>/dev/null || true
  # deregister the DerivedData copy so Safari only ever sees /Applications
  pluginkit -r "$root/app/Gloam/DerivedData/Build/Products/Release/Gloam.app/Contents/PlugIns/Gloam Extension.appex" 2>/dev/null || true
  rm -rf /Applications/Gloam.app
  ditto "$root/app/Gloam/DerivedData/Build/Products/Release/Gloam.app" /Applications/Gloam.app
  /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f /Applications/Gloam.app
  pluginkit -a "/Applications/Gloam.app/Contents/PlugIns/Gloam Extension.appex"
}

ensure_venv
gen_icons
build_engine
sync_extension
build_app
if [ "${1:-}" = "--no-install" ]; then
  echo "Done (no install): $root/app/Gloam/DerivedData/Build/Products/Release/Gloam.app"
else
  install_app
  echo "Done: /Applications/Gloam.app"
fi
echo "Temp-extension folder (Safari > Settings > Developer): $root/build/gloam"
