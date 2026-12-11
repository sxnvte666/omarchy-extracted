#!/bin/bash
# port/launch in a scratch repo and HOME (stub quickshell and setpriv): a first launch creates the
# config and the dock's Terminal and Browser launchers; with a config it adds nothing. port/run
# hands helpers the real profile's config.
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }

repo=$tmp/repo
mkdir -p "$repo/port/bin" "$repo/shell" "$tmp/bin" "$tmp/home/.local/state/omarchy/current/theme"
ln -s "$root/applications" "$repo/applications"
cp "$root"/port/{launch,run,dock-entries,session.default.json} "$repo/port/"
for stub in quickshell setpriv; do printf '#!/bin/sh\n' >"$tmp/bin/$stub"; done
printf '#!/bin/sh\necho "$OMARCHY_PORT_CONFIG"\n' >"$repo/port/bin/show-config"
chmod +x "$tmp"/bin/* "$repo/port/bin/show-config"
unset XDG_DATA_HOME OMARCHY_PORT_CONFIG
export HOME=$tmp/home PATH=$tmp/bin:$PATH
apps=$HOME/.local/share/applications

"$repo/port/launch" --standalone
cmp -s "$repo/port/session.json" "$repo/port/session.default.json" || fail "config not created"
grep -qxF "Exec=\"$repo/port/run\" omarchy-launch-terminal" "$apps/omarchy-terminal.desktop" || fail "terminal entry"
grep -qxF "Exec=\"$repo/port/run\" omarchy-launch-browser %U" "$apps/omarchy-browser.desktop" || fail "browser entry"
grep -q '^MimeType=' "$apps/omarchy-browser.desktop" && fail "browser entry claims links"
[[ -s $HOME/.local/share/icons/hicolor/512x512/apps/omarchy-terminal.png ]] || fail "icon"

rm "$apps"/*
"$repo/port/launch" --standalone
[[ -z $(ls -A "$apps") ]] || fail "entries added although a config exists"
[[ $("$repo/port/run" show-config) == "$repo/port/session.json" ]] || fail "port/run config"
echo "launch-test: passed"
