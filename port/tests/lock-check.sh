#!/bin/bash
set -euo pipefail

if [[ ${OMARCHY_TEST_BUS:-} != "1" ]]; then
  exec dbus-run-session -- env OMARCHY_TEST_BUS=1 "$0" "$@"
fi
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)
tmp=$(mktemp -d)
parent_wayland=$WAYLAND_DISPLAY
unset HYPRLAND_INSTANCE_SIGNATURE DISPLAY
export AQ_BACKENDS=wayland
printf 'hl.monitor({ output = "HEADLESS-1", mode = "1280x720@60", position = "0x0", scale = 1 })\n' >"$tmp/hyprland.lua"
WAYLAND_DISPLAY=$parent_wayland Hyprland -c "$tmp/hyprland.lua" >"$tmp/hyprland.log" 2>&1 &
compositor=$!
shell_pid=""
cleanup() {
  [[ -z $shell_pid ]] || kill -TERM "$shell_pid" 2>/dev/null || true
  kill -TERM "$compositor" 2>/dev/null || true
  wait "$compositor" 2>/dev/null || true
  rm -rf "$tmp"
}
trap cleanup EXIT

instance=""
socket=""
for (( i=0; i<30; i++ )); do
  data=$(hyprctl instances -j 2>/dev/null || true)
  instance=$(jq -r --argjson pid "$compositor" '.[] | select(.pid == $pid) | .instance' <<<"${data:-[]}")
  socket=$(jq -r --argjson pid "$compositor" '.[] | select(.pid == $pid) | .wl_socket' <<<"${data:-[]}")
  [[ -z $instance || -z $socket ]] || break
  sleep 0.3
done
[[ -n $instance && -n $socket ]] || { printf 'Nested compositor did not start\n' >&2; exit 1; }
export HYPRLAND_INSTANCE_SIGNATURE=$instance WAYLAND_DISPLAY=$socket OMARCHY_PATH=$root
export PATH="$root/port/bin:/usr/bin:/bin"
export OMARCHY_PORT_CONFIG="$tmp/shell.json"
export QS_DISABLE_FILE_WATCHER=1
jq '.disabledPlugins |= (map(select(. != "omarchy.lock")) + ["omarchy.clipboard", "omarchy.notifications"] | unique)' "$root/port/session.json" >"$OMARCHY_PORT_CONFIG"
quickshell -n -p "$root/shell" >"$tmp/shell.log" 2>&1 &
shell_pid=$!
sleep 8
[[ $(quickshell ipc -p "$root/shell" call lock lock) == "ok" ]] || { printf 'Lock did not start\n' >&2; exit 1; }
sleep 2
status=$(quickshell ipc -p "$root/shell" call lock status)
jq -e '.locked == true and .secure == true and .passwordPam == true' <<<"$status" >/dev/null || { printf 'Lock was not secure\n' >&2; exit 1; }
printf 'Enter your normal password in the nested Hyprland window. Ctrl+C cancels the test.\n'
for (( i=0; i<120; i++ )); do
  if [[ $(quickshell ipc -p "$root/shell" call lock isLocked) == "false" ]]; then
    printf 'Nested lock accepted the password.\n'
    exit 0
  fi
  sleep 1
done
printf 'Lock test timed out; closing only the nested session.\n' >&2
exit 1
