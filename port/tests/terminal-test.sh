#!/bin/bash
# Default terminal: port/bin/omarchy-default-terminal and the xdg-terminal-exec stand-in, with
# stub terminals and a scratch HOME (nothing opens, the real ~/.config is untouched).
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/stub" "$tmp/home/.config"
for t in kitty foot ghostty; do
  printf '#!/bin/sh\necho "%s $*"\n' "$t" >"$tmp/stub/$t"
done
printf '#!/bin/sh\necho "notify $*" >>"%s/notified"\n' "$tmp" >"$tmp/stub/omarchy-notification-send"
chmod +x "$tmp/stub/"*
export HOME=$tmp/home XDG_CONFIG_HOME=$tmp/home/.config OMARCHY_PATH=$root
export PATH=$tmp/stub:$root/port/bin:/usr/bin:/bin
fail() { echo "FAIL: $*" >&2; exit 1; }
expect() { [[ $1 == "$2" ]] || fail "got '$1', want '$2'"; }

# No list: Kitty, the port's old fixed terminal.
expect "$(xdg-terminal-exec --print-id)" kitty.desktop
expect "$(xdg-terminal-exec --app-id=org.omarchy.x --title=T --dir=/tmp -e echo hi)" \
  "kitty --class=org.omarchy.x --directory=/tmp --title=T echo hi"

omarchy-default-terminal foot >/dev/null
expect "$(omarchy-default-terminal)" foot
expect "$(xdg-terminal-exec --app-id=a --dir=/d -e ls -l)" "foot --app-id=a --working-directory=/d ls -l"

omarchy-default-terminal ghostty >/dev/null
expect "$(xdg-terminal-exec --title=Omarchy -e bash -c 'x y')" "ghostty --title=Omarchy -e bash -c x y"

# Not installed: refuses, list unchanged.
if omarchy-default-terminal alacritty 2>/dev/null; then fail "alacritty should be refused"; fi
expect "$(omarchy-default-terminal)" ghostty
grep -q 'not installed' "$tmp/notified" || fail "no refusal notification"

# A listed terminal that is gone falls through to Kitty.
rm "$tmp/stub/ghostty"
expect "$(xdg-terminal-exec --print-id)" kitty.desktop

# The port's launchers go through it.
printf 'foot.desktop\n' >"$XDG_CONFIG_HOME/xdg-terminals.list"
printf '#!/bin/sh\n[ "$1" = -f ] && shift\nexec "$@"\n' >"$tmp/stub/setsid"; chmod +x "$tmp/stub/setsid"
out=$(cd /tmp && omarchy-launch-tui btop)
[[ $out == "foot --app-id=org.omarchy.btop --working-directory=/tmp sh -c "* ]] || fail "launch-tui: $out"
out=$(omarchy-launch-floating-terminal-with-presentation true)
[[ $out == "foot --app-id=org.omarchy.terminal --title=Omarchy bash -c true; "* ]] || fail "floating: $out"
echo "terminal-test: ok"
