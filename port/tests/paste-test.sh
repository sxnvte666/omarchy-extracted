#!/bin/bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)
tmp=$(mktemp -d)
parent_wayland=$WAYLAND_DISPLAY
unset HYPRLAND_INSTANCE_SIGNATURE DISPLAY
export AQ_BACKENDS=wayland
printf 'hl.monitor({ output = "HEADLESS-1", mode = "1280x720@60", position = "0x0", scale = 1 })\n' >"$tmp/hyprland.lua"
WAYLAND_DISPLAY=$parent_wayland Hyprland -c "$tmp/hyprland.lua" >"$tmp/hyprland.log" 2>&1 &
compositor=$!
terminal=""
cleanup() {
  [[ -z $terminal ]] || kill -TERM "$terminal" 2>/dev/null || true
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
export HYPRLAND_INSTANCE_SIGNATURE=$instance WAYLAND_DISPLAY=$socket
printf 'isolated-paste-test' | wl-copy
kitty --class kitty sh -c 'IFS= read -r line; printf %s "$line" > "$1"' sh "$tmp/result" >"$tmp/kitty.log" 2>&1 &
terminal=$!
sleep 4
"$root/port/bin/omarchy-paste-shortcut"
sleep 1
hyprctl dispatch 'hl.dsp.send_key_state({ mods = "", key = "Return", state = "down" })' >/dev/null
sleep 0.05
hyprctl dispatch 'hl.dsp.send_key_state({ mods = "", key = "Return", state = "up" })' >/dev/null
sleep 1
[[ -f $tmp/result && $(<"$tmp/result") == "isolated-paste-test" ]]
printf 'Clipboard paste into Kitty passed\n'
