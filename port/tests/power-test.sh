#!/bin/bash
# Nested check of port/bin/omarchy-system. A stub loginctl records the call
# instead of rebooting; logout really exits the nested compositor only.
set -euo pipefail

if [[ ${OMARCHY_TEST_BUS:-} != "1" ]]; then
  exec dbus-run-session -- env OMARCHY_TEST_BUS=1 "$0" "$@"
fi
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)
tmp=$(mktemp -d)
parent_wayland=$WAYLAND_DISPLAY
unset HYPRLAND_INSTANCE_SIGNATURE DISPLAY
export AQ_BACKENDS=wayland OMARCHY_PATH=$root
mkdir "$tmp/stub"
printf '#!/bin/sh\nprintf "%%s\\n" "$*" >>"%s/calls"\n' "$tmp" >"$tmp/stub/loginctl"
chmod +x "$tmp/stub/loginctl"
export PATH="$tmp/stub:$root/port/bin:/usr/bin:/bin"
[[ $(command -v loginctl) == "$tmp/stub/loginctl" ]] || { echo "stub loginctl not first in PATH" >&2; exit 1; }

printf 'hl.monitor({ output = "", mode = "1280x720@60", position = "0x0", scale = 1 })\n' >"$tmp/hyprland.lua"
WAYLAND_DISPLAY=$parent_wayland Hyprland -c "$tmp/hyprland.lua" >"$tmp/hyprland.log" 2>&1 &
compositor=$!
cleanup() {
  kill -TERM "$compositor" 2>/dev/null || true
  wait "$compositor" 2>/dev/null || true
  rm -rf "$tmp"
}
trap cleanup EXIT
for (( i=0; i<30; i++ )); do
  data=$(hyprctl instances -j 2>/dev/null || true)
  instance=$(jq -r --argjson pid "$compositor" '.[] | select(.pid == $pid) | .instance' <<<"${data:-[]}")
  socket=$(jq -r --argjson pid "$compositor" '.[] | select(.pid == $pid) | .wl_socket' <<<"${data:-[]}")
  [[ -z $instance || -z $socket ]] || break
  sleep 0.3
done
[[ -n ${instance:-} && -n ${socket:-} ]] || { echo "Nested compositor did not start" >&2; exit 1; }
export HYPRLAND_INSTANCE_SIGNATURE=$instance WAYLAND_DISPLAY=$socket

fail() { echo "FAIL: $*" >&2; exit 1; }
for action in reboot shutdown firmware; do
  : >"$tmp/calls"
  kitty >/dev/null 2>&1 &
  for (( i=0; i<30; i++ )); do (( $(hyprctl clients -j | jq length) > 0 )) && break; sleep 0.3; done
  (( $(hyprctl clients -j | jq length) > 0 )) || fail "$action: test window did not open"
  status=0
  omarchy-system "$action" --execute || status=$?
  expected="reboot"
  [[ $action == shutdown ]] && expected="poweroff"
  [[ $action == firmware ]] && expected="reboot --firmware-setup"
  if [[ $action == firmware ]] && ! busctl call org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager CanRebootToFirmwareSetup 2>/dev/null | grep -q '"yes"'; then
    (( status != 0 )) && [[ ! -s $tmp/calls ]] || fail "firmware: should refuse without support"
  else
    (( status == 0 )) || fail "$action exited $status"
    [[ $(<"$tmp/calls") == "$expected" ]] || fail "$action called loginctl '$(<"$tmp/calls")'"
  fi
  (( $(hyprctl clients -j | jq length) == 0 )) || fail "$action left windows open"
  echo "ok $action -> loginctl $expected"
done

: >"$tmp/calls"
omarchy-system suspend
[[ $(<"$tmp/calls") == "suspend" ]] || fail "suspend called loginctl '$(<"$tmp/calls")'"
echo "ok suspend -> loginctl suspend"

omarchy-system logout --execute
for (( i=0; i<20; i++ )); do kill -0 "$compositor" 2>/dev/null || break; sleep 0.3; done
kill -0 "$compositor" 2>/dev/null && fail "logout did not exit the nested compositor"
echo "ok logout exited the nested compositor"
echo "Power test passed"
