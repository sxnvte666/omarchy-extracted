#!/bin/bash
# Installs the Omarchy shell port (README.md, "Installation") for the current user.
# DRY-RUN BY DEFAULT: without --apply it only prints what it would do. It never runs sudo,
# emerge, rc-update or anything system-wide; it prints those for you to run.
#
#   bash install.sh [--apply] [--dir DIR]
#   curl -fsSL https://raw.githubusercontent.com/sxnvte666/omarchy-extracted/main/install.sh | bash
#   curl -fsSL .../install.sh | bash -s -- --apply
#
# Run from a clone, it uses that clone. Piped, it clones into --dir (default
# ~/.local/share/omarchy-gentoo), or updates the clone already there.
set -euo pipefail

REPO_URL=https://github.com/sxnvte666/omarchy-extracted.git
APPLY=0
problems=0
missing=()
recommended=()

say() { printf '%s\n' "$*"; }
problem() { say "  ! $*"; problems=$((problems + 1)); }

# Every change goes through run: printed in a dry run, run with --apply.
run() {
  if (( APPLY )); then
    say "  + $(printf '%q ' "$@")"
    "$@"
  else
    say "  would run: $(printf '%q ' "$@")"
  fi
}

usage() {
  say "Usage: install.sh [--apply] [--dir DIR]"
  say "  --apply    install; without it nothing is changed (dry run)"
  say "  --dir DIR  where to clone when not run from a clone (default ~/.local/share/omarchy-gentoo)"
}

check_commands() {
  say "Requirements"
  local entry cmd atom
  # command:package; the shell does not start, or the installer cannot work, without these.
  for entry in git:dev-vcs/git curl:net-misc/curl quickshell:gui-apps/quickshell \
    Hyprland:gui-wm/hyprland jq:app-misc/jq socat:net-misc/socat lua5.4:dev-lang/lua:5.4 \
    wl-copy:gui-apps/wl-clipboard ffmpeg:media-video/ffmpeg loginctl:sys-auth/elogind; do
    cmd=${entry%%:*} atom=${entry#*:}
    command -v "$cmd" >/dev/null 2>&1 || { problem "missing $cmd ($atom)"; missing+=("$atom"); }
  done
  # README's other packages: features that need them do not work without them.
  for entry in kitty:x11-terms/kitty grim:gui-apps/grim slurp:gui-apps/slurp \
    hyprsunset:gui-apps/hyprsunset hyprpicker:gui-apps/hyprpicker zenity:gnome-extra/zenity \
    fastfetch:app-misc/fastfetch xdg-open:x11-misc/xdg-utils \
    gpu-screen-recorder:media-video/gpu-screen-recorder tesseract:app-text/tesseract at:sys-process/at; do
    cmd=${entry%%:*} atom=${entry#*:}
    command -v "$cmd" >/dev/null 2>&1 || { say "  - missing $cmd ($atom), recommended"; recommended+=("$atom"); }
  done
  python3 -c 'import gi' >/dev/null 2>&1 || { say "  - missing PyGObject (dev-python/pygobject), recommended"; recommended+=(dev-python/pygobject); }
  (( ${#missing[@]} + ${#recommended[@]} )) || say "  ok: all found"

  local version
  if command -v Hyprland >/dev/null 2>&1; then
    version=$(Hyprland --version 2>/dev/null | sed -n '1s/^Hyprland \([0-9]*\.[0-9]*\).*/\1/p')
    if [[ -z $version ]] || (( ${version%%.*} == 0 && ${version#*.} < 57 )); then
      problem "Hyprland 0.57 or newer is needed (found: ${version:-unknown})"
    fi
  fi
  [[ -d /run/openrc ]] || say "  - OpenRC does not seem to be running: this port is made for Gentoo with OpenRC and elogind"
}

check_hyprland_config() {
  say "Hyprland config"
  if [[ -f $hypr_conf ]]; then
    say "  ok: $hypr_conf"
  elif [[ -f ${hypr_conf%.lua}.conf ]]; then
    problem "only ${hypr_conf%.lua}.conf found: the shell needs a Hyprland Lua config (hyprland.lua)"
  else
    problem "no $hypr_conf: the shell needs a Hyprland Lua config"
  fi
}

# Print, never kill: the user decides what to stop.
check_competitors() {
  say "Other shells, bars, notification daemons and polkit agents"
  local name line pid found=0
  for name in mako dunst swaync fnott waybar ags hyprpanel hyprpolkitagent lxpolkit \
    polkit-gnome-authentication-agent-1 polkit-kde-authentication-agent-1; do
    if pgrep -x "$name" >/dev/null 2>&1; then problem "$name is running: stop it and remove it from your autostart"; found=1; fi
  done
  while IFS= read -r line; do
    [[ -n $line && $line != *" -p $root/shell"* ]] || continue
    problem "another Quickshell is running: ${line#* }"; found=1
  done < <(pgrep -a -x quickshell 2>/dev/null || true)
  pid=$(busctl --user call org.freedesktop.DBus / org.freedesktop.DBus GetConnectionUnixProcessID s \
    org.freedesktop.Notifications 2>/dev/null | awk '{print $2}') || true
  if [[ -n $pid ]] && ! tr '\0' ' ' <"/proc/$pid/cmdline" 2>/dev/null | grep -qF -- "-p $root/shell"; then
    problem "process $pid ($(cat "/proc/$pid/comm" 2>/dev/null || echo unknown)) owns org.freedesktop.Notifications"
    found=1
  fi
  (( found )) || say "  ok: none found"
}

# Run from a clone: use it. Piped (no script file): clone into $root, or update the clone there.
get_clone() {
  local url
  say "Clone: $root"
  if [[ ! -e $root ]]; then
    run git clone --recursive "$REPO_URL" "$root"
    return
  fi
  if (( from_clone )); then
    say "  ok: running from this clone"
  elif ! url=$(git -C "$root" remote get-url origin 2>/dev/null) || [[ ${url%.git} != "${REPO_URL%.git}" ]]; then
    problem "$root exists but is not a clone of $REPO_URL: pick another --dir"
    return
  elif [[ -n $(git --no-optional-locks -C "$root" status --porcelain 2>/dev/null) ]]; then
    problem "$root has local changes: commit or stash them, or update it by hand"
    return
  else
    run git -C "$root" pull --ff-only
  fi
  if (( !from_clone )) || ! compgen -G "$root/backgrounds/*/*" >/dev/null; then
    run git -C "$root" submodule update --init --recursive
  fi
}

setup_look() {
  say "Wallpapers and theme"
  run "$root/port/backgrounds-convert"
  if [[ -L $root/port/theme && -L $root/port/background ]]; then
    say "  ok: theme $(basename "$(readlink "$root/port/theme")") and a wallpaper are set"
    return
  fi
  # theme-set also picks the theme's first wallpaper when none is set.
  local theme=tokyo-night
  [[ -L $root/port/theme ]] && theme=$(basename "$(readlink "$root/port/theme")")
  run "$root/port/theme-set" "$theme"
}

link_commands() {
  say "Commands in ~/.local/bin"
  local bin=$HOME/.local/bin name target link made=0
  for name in omarchy:port/omarchy omarchy-shell:port/omarchy-ipc; do
    target=$root/${name#*:} link=$bin/${name%%:*}
    if [[ -L $link && $(readlink -f -- "$link") == "$(readlink -f -- "$target" 2>/dev/null || echo "$target")" ]]; then
      say "  ok: $link"
    elif [[ -e $link || -L $link ]]; then
      say "  - $link exists and is not this port's: left alone"
    else
      [[ -d $bin ]] || (( made )) || { run mkdir -p "$bin"; made=1; }
      run ln -s "$target" "$link"
    fi
  done
  [[ :$PATH: == *":$bin:"* ]] || say "  - $bin is not on your PATH: add it to use omarchy and omarchy-shell"
}

setup_hyprland() {
  say "Hyprland: start the shell and its keys"
  [[ -f $hypr_conf ]] || return 0
  local file=$root/port/hypr/shell.lua
  if grep -qF -- "$file" "$hypr_conf"; then
    say "  ok: $hypr_conf already loads $file"
    return
  fi
  if grep -rqE --include='*.lua' -- 'port/launch|port/omarchy-ipc' "$(dirname "$hypr_conf")"; then
    say "  - your Hyprland config already starts this shell or binds its keys (a manual install):"
    say "    not adding $file, which would start it twice"
    return
  fi
  local backup
  backup=$hypr_conf.bak-omarchy-$(date +%Y%m%d%H%M%S)
  run cp -p -- "$hypr_conf" "$backup"
  if (( APPLY )); then
    printf '\n-- Omarchy shell (Gentoo port), added by install.sh\npcall(dofile, "%s")\n' "$file" >>"$hypr_conf"
  fi
  say "  $( (( APPLY )) || printf 'would ')append to $hypr_conf: pcall(dofile, \"$file\")"
  say "  It binds Super+Space, Super+Alt+Space, Super+Ctrl+V, Super+Shift+L, Super+Ctrl+Space,"
  say "  Print, Alt+Print and Super+M: a key your config binds too runs both."
}

print_manual_steps() {
  say ""
  say "To do by hand"
  if (( ${#missing[@]} + ${#recommended[@]} )); then
    say "  sudo emerge -av ${missing[*]} ${recommended[*]}"
  fi
  rc-update show default 2>/dev/null | grep -qw atd ||
    say "  sudo rc-update add atd default && sudo rc-service atd start   # reminders"
  say "  Try it in a window first: $root/port/try-nested"
  say "  Then log out and back in: the shell starts with Hyprland."
}

main() {
  local dir=""
  while (( $# )); do
    case $1 in
      --apply) APPLY=1 ;;
      --dir) (( $# >= 2 )) || { usage >&2; exit 2; }; dir=$2; shift ;;
      -h|--help) usage; exit 0 ;;
      *) usage >&2; exit 2 ;;
    esac
    shift
  done

  from_clone=0
  local self=${BASH_SOURCE[0]:-} here
  if [[ -n $self && -f $self ]] && here=$(cd -- "$(dirname -- "$self")" && pwd -P) && [[ -x $here/port/launch ]]; then
    root=$here from_clone=1
  else
    root=$(realpath -m -- "${dir:-$HOME/.local/share/omarchy-gentoo}")
  fi
  hypr_conf=${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprland.lua

  if (( APPLY )); then say "Installing the Omarchy shell port"; else say "DRY RUN: nothing is changed. Run again with --apply to install."; fi
  say ""
  check_commands
  check_hyprland_config
  check_competitors
  if (( APPLY && problems )); then
    say ""
    say "Not installing: fix the $problems problem(s) marked ! above."
    print_manual_steps
    exit 1
  fi
  get_clone
  if (( APPLY && problems )); then exit 1; fi
  setup_look
  link_commands
  setup_hyprland
  print_manual_steps
  (( APPLY )) || printf '\nDRY RUN: nothing was changed. Found %s problem(s).\n' "$problems"
}

main "$@"
