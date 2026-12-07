#!/bin/bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/port" "$tmp/themes/nord"
cp "$root/port/theme-set" "$tmp/port/theme-set"
# App theme files are covered by theme-sync-test.sh.
printf '#!/bin/sh\n' >"$tmp/port/theme-sync" && chmod +x "$tmp/port/theme-sync"
cp "$root/themes/nord/colors.toml" "$tmp/themes/nord/colors.toml"
export WAYLAND_DISPLAY=""
"$tmp/port/theme-set" nord >/dev/null
[[ $(readlink "$tmp/port/theme") == "../themes/nord" ]]
if "$tmp/port/theme-set" ../nord >/dev/null 2>&1; then exit 1; fi
[[ $(readlink "$tmp/port/theme") == "../themes/nord" ]]
rm "$tmp/port/theme"
printf 'keep\n' >"$tmp/port/theme"
if "$tmp/port/theme-set" nord >/dev/null 2>&1; then exit 1; fi
[[ $(<"$tmp/port/theme") == "keep" ]]
rm "$tmp/port/theme"

# The wallpaper follows the theme unless it is a custom one.
cp "$root/port/wallpaper-set" "$tmp/port/wallpaper-set"
mkdir -p "$tmp/themes/gruvbox" "$tmp/themes/noir" "$tmp/cache/omarchy/backgrounds/nord" "$tmp/cache/omarchy/backgrounds/gruvbox" "$tmp/custom"
cp "$root/themes/gruvbox/colors.toml" "$tmp/themes/gruvbox/colors.toml"
cp "$root/themes/noir/colors.toml" "$tmp/themes/noir/colors.toml"
jpeg() { printf '\xff\xd8\xff\xe0\x00\x10JFIF\x00\x01\x01\x00\x00\x01\x00\x01\x00\x00\xff\xd9' >"$1"; }
jpeg "$tmp/cache/omarchy/backgrounds/nord/1-b.jpg"
jpeg "$tmp/cache/omarchy/backgrounds/nord/0-a.jpg"
jpeg "$tmp/cache/omarchy/backgrounds/gruvbox/0-g.jpg"
jpeg "$tmp/cache/omarchy/backgrounds/gruvbox/1-h.jpg"
jpeg "$tmp/custom/mine.jpg"
export XDG_CACHE_HOME=$tmp/cache
"$tmp/port/theme-set" nord >/dev/null
[[ $(readlink "$tmp/port/background") == "$tmp/cache/omarchy/backgrounds/nord/0-a.jpg" ]]
"$tmp/port/theme-set" gruvbox >/dev/null
[[ $(readlink "$tmp/port/background") == "$tmp/cache/omarchy/backgrounds/gruvbox/0-g.jpg" ]]
"$tmp/port/theme-set" noir >/dev/null
[[ $(readlink "$tmp/port/background") == "$tmp/cache/omarchy/backgrounds/gruvbox/0-g.jpg" ]]
"$tmp/port/wallpaper-set" "$tmp/custom/mine.jpg" >/dev/null
"$tmp/port/theme-set" nord >/dev/null
[[ $(readlink "$tmp/port/background") == "$tmp/custom/mine.jpg" ]]

# Picking an Omarchy still switches to its theme; picking a custom wallpaper does not.
mkdir -p "$tmp/port/bin"
cp "$root/port/bin/omarchy-theme-bg-set" "$tmp/port/bin/"
printf '#!/bin/bash\nexit 0\n' >"$tmp/port/bin/omarchy-notification-send"
chmod +x "$tmp/port/bin/omarchy-notification-send"
bgset() { OMARCHY_PATH=$tmp PATH=$tmp/port/bin:$PATH "$tmp/port/bin/omarchy-theme-bg-set" "$1"; }
bgset "$tmp/cache/omarchy/backgrounds/nord/1-b.jpg"   # theme is nord already
[[ $(readlink "$tmp/port/theme") == "../themes/nord" ]]
[[ $(readlink "$tmp/port/background") == "$tmp/cache/omarchy/backgrounds/nord/1-b.jpg" ]]
"$tmp/port/theme-set" nord >/dev/null
bgset "$tmp/cache/omarchy/backgrounds/gruvbox/1-h.jpg"   # not gruvbox's first still
[[ $(readlink "$tmp/port/theme") == "../themes/gruvbox" ]]
[[ $(readlink "$tmp/port/background") == "$tmp/cache/omarchy/backgrounds/gruvbox/1-h.jpg" ]]
bgset "$tmp/custom/mine.jpg"
[[ $(readlink "$tmp/port/theme") == "../themes/gruvbox" ]]
[[ $(readlink "$tmp/port/background") == "$tmp/custom/mine.jpg" ]]
printf 'Theme selection, path validation, wallpaper follow and wallpaper-picks-theme passed\n'
