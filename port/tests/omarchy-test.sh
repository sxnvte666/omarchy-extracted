#!/bin/bash
# The `omarchy` command (port/omarchy -> upstream's dispatcher over port/bin) in a scratch repo with a
# stub port/theme-set: routes, upstream's theme names, the plugin refusal list (also from inside the
# shell's PATH), unknown commands. Then `omarchy commands --check` on the real port/bin (read-only).
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }

repo=$tmp/repo
mkdir -p "$repo/bin" "$repo/port/bin" "$repo/themes/tokyo-night" "$tmp/bin" "$tmp/home"
cp "$root/bin/omarchy" "$repo/bin/"
cp "$root/port/omarchy" "$repo/port/"
cp -P "$root/port/bin/omarchy" "$root/port/bin/omarchy-theme-set" "$root/port/bin/omarchy-plugin-enable" "$repo/port/bin/"
printf '#!/bin/sh\necho "theme-set:$*"\n' >"$repo/port/theme-set"
printf '#!/bin/sh\necho "upstream-enable:$*"\n' >"$repo/bin/omarchy-plugin-enable"
printf '#!/bin/sh\necho "notify:$*" >>"%s/notified"\n' "$tmp" >"$tmp/bin/omarchy-notification-send"
cp "$tmp/bin/omarchy-notification-send" "$tmp/bin/notify-send"
chmod +x "$repo/port/theme-set" "$repo/bin/omarchy-plugin-enable" "$tmp"/bin/*
export HOME=$tmp/home PATH=$tmp/bin:$PATH
unset OMARCHY_PATH

[[ $("$repo/port/omarchy" theme set "Tokyo Night") == theme-set:tokyo-night ]] || fail "display name"
[[ $("$repo/port/omarchy" theme set tokyo-night) == theme-set:tokyo-night ]] || fail "folder name"
"$repo/port/omarchy" theme --help | grep -q 'omarchy theme set <theme-name>' || fail "group help"

out=$("$repo/port/omarchy" plugin enable omarchy.dropbox 2>&1) && fail "refused plugin enabled"
[[ $out == *"not enabling omarchy.dropbox"* ]] || fail "refusal: $out"
[[ $("$repo/port/omarchy" plugin enable omarchy.battery) == upstream-enable:omarchy.battery ]] || fail "enable"
# The shell runs `omarchy` from port/bin; enable must still pass the refusal list (and notify off a TTY).
out=$(OMARCHY_PATH=$repo PATH=$repo/port/bin:$PATH omarchy plugin enable omarchy.tailscale 2>&1) && fail "in-shell enable"
[[ $out == *"not enabling omarchy.tailscale"* ]] || fail "in-shell refusal: $out"
grep -q 'notify:Plugin not enabled' "$tmp/notified" || fail "no notification for the menu"

if "$repo/port/omarchy" update >/dev/null 2>&1; then fail "unported command ran"; fi
"$root/port/omarchy" commands --check >/dev/null || fail "metadata check on port/bin"
echo "omarchy-test: passed"
