#!/bin/bash
# Transform the pristine darkreader build into the Gloam bundle.
# Post-build rebrand (not a source patch) so upstream bumps never conflict.
# MIT requires the license ship with the bundle: LICENSE.txt is exempt from
# the trace check. Internal identifiers (CSS classes, data attributes) are
# renamed too — safe because writer and reader both live in this bundle,
# including the site-fix configs, which is why *.config joins the pass.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
src="$root/darkreader/build/release/chrome"
out="$root/build/gloam"
icons="$root/icon/toolbar"
repo_url="https://github.com/kislow/gloam"

copy_bundle() {
  rm -rf "$out"
  mkdir -p "$out"
  rsync -a "$src/" "$out/"
  cp "$root/darkreader/LICENSE" "$out/LICENSE.txt"
}

slim_locales() {
  find "$out/_locales" -mindepth 1 -maxdepth 1 -type d ! -name en -exec rm -rf {} +
}

rebrand_strings() {
  # delete the dark-sites entry before renames can obscure it; generic
  # identifier renames run last so the URL rules see original domains
  sed -i '' '/^darkreader\.org$/d' "$out/config/dark-sites.config"
  # shellcheck disable=SC2016  # literal ${HELP_URL} is the point: it patches JS template literals
  find "$out" \( -name "*.js" -o -name "*.html" -o -name "*.json" -o -name "*.config" -o -name "*.css" -o -name "*.svg" \) -print0 |
    while IFS= read -r -d '' f; do
      sed -i '' \
        -e 's/Dark [Rr]eader/Gloam/g' \
        -e "s|support@darkreader\.org|$repo_url/issues|g" \
        -e "s|https://darkreader\.org[A-Za-z0-9/._-]*|$repo_url|g" \
        -e "s|darkreader\.org|${repo_url#https://}|g" \
        -e 's|icons/dr_|icons/gloam_|g' \
        -e 's|`${HELP_URL}/[^`]*`|`${HELP_URL}`|g' \
        -e 's/DarkReader/Gloam/g' \
        -e 's/darkreader/gloam/g' \
        "$f"
    done
  jq '.author = "Kadir Islow" | .homepage_url = "'"$repo_url"'"' \
    "$out/manifest.json" >"$out/manifest.json.tmp"
  mv "$out/manifest.json.tmp" "$out/manifest.json"
}

retheme() {
  # Gloam palette: Dark Reader's navy/teal/orange reads as their brand,
  # remap to twilight indigo/lavender/peach (matches the icon set)
  find "$out/ui" -name "*.css" -print0 |
    while IFS= read -r -d '' f; do
      sed -i '' \
        -e 's/#316e7d/#4f4880/g' \
        -e 's/#193945/#241f3d/g' \
        -e 's/#141e24/#131022/g' \
        -e 's/#53a1b3/#a89fd8/g' \
        -e 's/#255461/#38315c/g' \
        -e 's/#75b4c2/#bdb3e8/g' \
        -e 's/#e96c4c/#e8935c/g' \
        "$f"
    done
  cat >>"$out/ui/popup/style.css" <<'EOF'

/* Gloam modern overlay: native type, pill controls, hairline borders.
   overflow:hidden clips inner fills (track values, switch highlights)
   that otherwise poke square corners out of rounded containers. */
body {
  font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;
  border: none;
}
.button, .nav-button, .reset-button, .textbox, .select__textbox,
.multi-switch, .track, .toggle, .tab-panel__button, .checkbox,
.header__site-toggle, .header__app-toggle, .site-toggle, .mode-toggle {
  border-radius: 0.6rem;
  overflow: hidden;
}
.multi-switch__highlight, .track__value, .toggle__btn {
  border-radius: 0.45rem;
}
.button, .nav-button, .reset-button, .textbox, .select__textbox,
.multi-switch, .track, .toggle, .tab-panel__button,
.header__site-toggle, .header__app-toggle {
  border-width: 1px;
  border-color: rgba(205, 195, 240, 0.35);
}
EOF
}

strip_promo() {
  cat >>"$out/ui/popup/style.css" <<'EOF'

/* Gloam: promo surfaces removed (news feed, mobile promos, donate, birthday) */
.news-button, .news-section, .news,
.mobile-link-container, .mobile-links, .mobile-link,
.m-donate-group, .m-donate-button, .donate-link, .donate,
.birthday-container, .birthday-icon, .birthday-message, .birthday {
  display: none !important;
}

/* Gloam: reclaim the space the promo blocks used to fill */
body {
  height: 26rem;
}
html:not(.mobile):not(.preview) body.ext-tall {
  height: 30rem;
}
EOF
}

install_icons() {
  rm -f "$out"/icons/dr_*.png
  cp "$icons"/gloam_*.png "$out/icons/"
}

rebrand_assets() {
  local images="$out/ui/assets/images"
  # popup JS references the QR via a template literal, so the file must exist;
  # the mobile promo is CSS-hidden, so ship a transparent 1x1 in its place
  local blank="iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg=="
  printf '%s' "$blank" | openssl base64 -d -A >"$images/mobile-qr-code.png"
  printf '%s' "$blank" | openssl base64 -d -A >"$images/mobile-qr-code-firefox.png"
  # the Dark/Light mode toggle icons are the upstream mascot; use plain discs
  cat >"$images/mode-dark-32.svg" <<'EOF'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32">
  <circle cx="16" cy="16" r="13" fill="#171b42" stroke="#8a8fc0" stroke-width="2"/>
</svg>
EOF
  cat >"$images/mode-light-32.svg" <<'EOF'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32">
  <circle cx="16" cy="16" r="13" fill="#f8e8c8" stroke="#8a6a40" stroke-width="2"/>
</svg>
EOF
  find "$out" -name "*darkreader*" | while IFS= read -r f; do
    mv "$f" "$(printf '%s' "$f" | sed 's/darkreader/gloam/g')"
  done
  # these two drew upstream branding; replace content, not just the filename
  cp "$icons/gloam_256.png" "$images/gloam-icon-256x256.png"
  # geometry must match .header__logo (15rem x 1.5rem, background-size 100%),
  # i.e. the upstream wordmark's 1280x128 viewBox; -apple-system does not
  # resolve inside SVG-as-image, so name real fonts
  cat >"$images/gloam-type.svg" <<'EOF'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1280 128">
  <text x="0" y="106" font-family="Helvetica Neue, Helvetica, Arial, sans-serif"
    font-size="118" font-weight="800" letter-spacing="10" fill="#e8935c">GLOAM</text>
</svg>
EOF
}

verify() {
  local leftovers
  leftovers="$(grep -ril "dark reader\|darkreader\|icons/dr_" "$out" --exclude=LICENSE.txt || true)"
  leftovers="$leftovers$(find "$out" -iname "*darkreader*")"
  if [ -n "$leftovers" ]; then
    echo "branding leftovers in:" >&2
    echo "$leftovers" >&2
    exit 1
  fi
}

copy_bundle
slim_locales
rebrand_strings
retheme
strip_promo
install_icons
rebrand_assets
verify
echo "Gloam bundle: $out"
