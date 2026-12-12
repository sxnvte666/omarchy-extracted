#!/bin/bash
# install.sh in DRY-RUN ONLY, against a scratch HOME/XDG_* and stub process/bus/service tools.
# Every run must leave the scratch tree and the repo exactly as they were. Never add --apply here.
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }

mkdir -p "$tmp/bin" "$tmp/run"
touch "$tmp/out"
for stub in pgrep busctl rc-update; do printf '#!/bin/sh\nexit 1\n' >"$tmp/bin/$stub"; done
printf '#!/bin/sh\necho "Hyprland ${HYPR_VERSION:-0.57.2} built from branch"\n' >"$tmp/bin/Hyprland"
chmod +x "$tmp"/bin/*
export PATH=$tmp/bin:$PATH XDG_RUNTIME_DIR=$tmp/run
unset XDG_CONFIG_HOME XDG_CACHE_HOME XDG_DATA_HOME XDG_STATE_HOME OMARCHY_PATH

snapshot() {
  find "$tmp" "$root" \( -path "$root/port/state" -o -path "$tmp/out" \) -prune -o -printf '%p %y %s %T@ %l\n' | sort
}

# dry <home> <stdin|file> [args]: runs install.sh dry and checks that nothing changed.
dry() {
  local home=$1 how=$2 before after
  shift 2
  [[ " $* " != *" --apply "* ]] || fail "this test only dry-runs"
  before=$(snapshot)
  if [[ $how == stdin ]]; then
    HOME=$home bash -s -- "$@" <"$root/install.sh" >"$tmp/out" 2>&1 || true
  else
    HOME=$home bash "$root/install.sh" "$@" >"$tmp/out" 2>&1 || true
  fi
  after=$(snapshot)
  [[ $before == "$after" ]] || { diff <(echo "$before") <(echo "$after") >&2; fail "dry run wrote files"; }
  grep -q '^DRY RUN: nothing was changed' "$tmp/out" || fail "no dry-run banner"
  ! grep -qE '^(grep|find|git|bash): |line [0-9]+: ' "$tmp/out" || { cat "$tmp/out" >&2; fail "error output"; }
}
has() { grep -qF -- "$1" "$tmp/out" || { cat "$tmp/out" >&2; fail "missing: $1"; }; }
lacks() { ! grep -qF -- "$1" "$tmp/out" || { cat "$tmp/out" >&2; fail "unexpected: $1"; }; }

# (a) Fresh HOME, run from this clone.
fresh=$tmp/fresh
mkdir -p "$fresh/.config/hypr"
echo '-- user config' >"$fresh/.config/hypr/hyprland.lua"
dry "$fresh" file
has "ok: running from this clone"
has "would run: ln -s $root/port/omarchy-ipc $fresh/.local/bin/omarchy-shell"
has "would append to $fresh/.config/hypr/hyprland.lua: pcall(dofile, \"$root/port/hypr/shell.lua\")"
has "sudo rc-update add atd default"

# (b) HOME of an existing install: links and the Hyprland line are in place.
old=$tmp/existing
mkdir -p "$old/.config/hypr" "$old/.local/bin"
printf 'pcall(dofile, "%s/port/hypr/shell.lua")\n' "$root" >"$old/.config/hypr/hyprland.lua"
ln -s "$root/port/omarchy" "$old/.local/bin/omarchy"
ln -s "$root/port/omarchy-ipc" "$old/.local/bin/omarchy-shell"
dry "$old" file
has "ok: $old/.local/bin/omarchy-shell"
has "already loads $root/port/hypr/shell.lua"
lacks "would run: ln -s"
lacks "would run: cp"

# A manual install (README snippet) is not given shell.lua as well.
manual=$tmp/manual
mkdir -p "$manual/.config/hypr"
echo 'hl.exec_cmd(root .. "/port/launch --standalone")' >"$manual/.config/hypr/hyprland.lua"
dry "$manual" file
has "already starts this shell"
lacks "would append"

# (c) Piped (curl | bash): no clone at --dir yet.
dry "$fresh" stdin --dir "$tmp/clone"
has "would run: git clone --recursive https://github.com/sxnvte666/omarchy-extracted.git $tmp/clone"
lacks "running from this clone"

# Piped, with a clean clone already at the default location: updated, not cloned.
git clone -q --depth 1 "file://$root" "$old/.local/share/omarchy-gentoo"
git -C "$old/.local/share/omarchy-gentoo" remote set-url origin https://github.com/sxnvte666/omarchy-extracted
dry "$old" stdin
has "would run: git -C $old/.local/share/omarchy-gentoo pull --ff-only"
lacks "git clone"

# Piped, --dir holds something else.
mkdir -p "$tmp/other/.git"
dry "$fresh" stdin --dir "$tmp/other"
has "is not a clone of"

# Refusals: a non-Lua config, an old Hyprland, a competing daemon.
conf=$tmp/conf
mkdir -p "$conf/.config/hypr"
touch "$conf/.config/hypr/hyprland.conf"
printf '#!/bin/sh\n[ "$1" = -x ] && [ "$2" = mako ]\n' >"$tmp/bin/pgrep"
HYPR_VERSION=0.52.1 dry "$conf" file
has "the shell needs a Hyprland Lua config"
has "Hyprland 0.57 or newer is needed (found: 0.52)"
has "mako is running"
echo "install-dryrun-test: passed"
