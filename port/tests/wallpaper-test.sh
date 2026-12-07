#!/bin/bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/port"
cp "$root/port/wallpaper-set" "$tmp/port/wallpaper-set"
cp "$root/themes/tokyo-night/preview.png" "$tmp/image.png"
printf 'not an image\n' >"$tmp/text"
export WAYLAND_DISPLAY=""
"$tmp/port/wallpaper-set" "$tmp/image.png" >/dev/null
[[ $(readlink "$tmp/port/background") == "$tmp/image.png" ]]
if "$tmp/port/wallpaper-set" "$tmp/text" >/dev/null 2>&1; then exit 1; fi
[[ $(readlink "$tmp/port/background") == "$tmp/image.png" ]]
rm "$tmp/port/background"
printf 'keep\n' >"$tmp/port/background"
if "$tmp/port/wallpaper-set" "$tmp/image.png" >/dev/null 2>&1; then exit 1; fi
[[ $(<"$tmp/port/background") == "keep" ]]
printf 'Wallpaper selection and validation passed\n'
