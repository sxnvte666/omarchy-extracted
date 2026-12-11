#!/bin/bash
# port/theme-sync with a scratch HOME and a stub pkill: renders every template, replaces the
# port's old current/theme link without touching the theme it pointed to, and honours the off switch.
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }

mkdir -p "$tmp/repo/port/state" "$tmp/bin" "$tmp/home/.local/state/omarchy/current"
for d in bin default themes; do ln -s "$root/$d" "$tmp/repo/$d"; done
cp -a "$root/port/bin" "$root/port/theme-sync" "$tmp/repo/port/"
ln -s ../themes/nord "$tmp/repo/port/theme"
printf '#!/bin/sh\necho "$*" >>"%s/signals"\n' "$tmp" >"$tmp/bin/pkill"
chmod +x "$tmp/bin/pkill"
unset T3CODE_HOME
export HOME=$tmp/home XDG_RUNTIME_DIR=$tmp PATH=$tmp/bin:$PATH
current=$HOME/.local/state/omarchy/current
ln -s "$tmp/repo/port/theme" "$current/theme"

mkdir -p "$HOME/.t3/userdata"
# theme-sync must release its lock before the T3 Code helper takes it, or both wait forever.
timeout 60 "$tmp/repo/port/theme-sync" || fail "sync"
bg=$(sed -nE 's/^background *= *"(#[0-9a-fA-F]{6})".*/\1/p' "$root/themes/nord/colors.toml")
[[ $(jq -r .canvas "$HOME/.t3/userdata/themes/omarchy.json") == "$bg" ]] || fail "T3 Code theme"
[[ -d $current/theme && ! -L $current/theme ]] || fail "current/theme is not a generated folder"
[[ $(<"$current/theme.name") == nord ]] || fail "theme.name"
[[ -e $current/next-theme ]] && fail "staging folder left behind"
[[ -f $root/themes/nord/colors.toml && ! -e $root/themes/nord/kitty.conf ]] || fail "theme folder was written to"
for f in kitty.conf btop.theme neovim.lua claude.json; do [[ -s $current/theme/$f ]] || fail "$f missing"; done
grep -l --exclude="*.png" "{{" "$current/theme"/* && fail "unrendered tokens"
grep -qx "background $(sed -nE 's/^background *= *"(#[0-9a-fA-F]{6})".*/\1/p' "$root/themes/nord/colors.toml")" "$current/theme/kitty.conf" ||
  fail "kitty background is not nord's"
grep -q 'SIGUSR1 -x kitty' "$tmp/signals" && grep -q 'SIGUSR2 -x btop' "$tmp/signals" || fail "kitty/btop not reloaded"

"$tmp/repo/port/theme-sync" || fail "second sync"
touch "$tmp/repo/port/state/theme-sync-off"
"$tmp/repo/port/theme-sync" || fail "off"
[[ $(readlink "$current/theme") == "$tmp/repo/port/theme" ]] || fail "off did not restore the link"
echo "theme-sync-test: passed"
