#!/bin/bash
# One command: darkreader engine -> icons -> Gloam rebrand -> wrapper -> /Applications.
# Temporary-extension testing loads build/gloam directly (Safari > Developer).
# Ad-hoc signed: Safari needs Settings > Developer > "Allow unsigned extensions".
# Swap CODE_SIGN_IDENTITY for a "Developer ID Application" cert once one is provisioned.
set -euo pipefail

root="$(cd "$(dirname "$0")" && pwd)"
resources="$root/app/Gloam/Gloam Extension/Resources"
venv="$root/tools/.venv"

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
  cd "$root/darkreader"
  [ -d node_modules ] || npm ci
  npm run build
}

sync_extension() {
  "$root/rebrand.sh"
  rsync -a --delete --exclude Info.plist "$root/build/gloam/" "$resources/"
}

build_app() {
  cd "$root/app/Gloam"
  xcodebuild -project Gloam.xcodeproj -scheme Gloam -configuration Release \
    CODE_SIGN_IDENTITY=- -derivedDataPath ./DerivedData build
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
install_app
echo "Done: /Applications/Gloam.app"
echo "Temp-extension folder (Safari > Settings > Developer): $root/build/gloam"
