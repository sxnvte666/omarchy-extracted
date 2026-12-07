#!/bin/bash
# Nested check of idle auto-lock, lock-before-suspend and the sleep monitor's
# lifetime. Needs no password; leave the nested window alone while it runs.
# Holds a real (delay) suspend inhibitor on the host while the shell runs.
set -uo pipefail
if [[ ${OMARCHY_TEST_BUS:-} != "1" ]]; then
  exec dbus-run-session -- env OMARCHY_TEST_BUS=1 "$0" "$@"
fi
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)
tmp=$(mktemp -d); parent=$WAYLAND_DISPLAY; shell=""; comp=""
unset HYPRLAND_INSTANCE_SIGNATURE DISPLAY
export AQ_BACKENDS=wayland OMARCHY_PATH=$root OMARCHY_PORT_CONFIG=$tmp/shell.json
fail() { echo "FAIL: $*" >&2; exit 1; }
inhibitors() { elogind-inhibit --list --no-pager 2>/dev/null | grep -c "Lock screen before suspend"; }
cleanup() {
  [[ -z $shell ]] || kill "$shell" 2>/dev/null
  [[ -z $comp ]] || { kill "$comp" 2>/dev/null; wait "$comp" 2>/dev/null; }
  rm -rf "$tmp"
}
trap cleanup EXIT
before=$(inhibitors)

session() { # $1 = idle lock seconds
  jq --argjson lock "$1" '.idle = {screensaver: 0, lock: $lock} | .disabledPlugins = ((.disabledPlugins + ["omarchy.clipboard", "omarchy.polkit"]) | unique)' \
    "$root/port/session.json" >"$OMARCHY_PORT_CONFIG"
  printf 'hl.monitor({ output = "", mode = "1280x720@60", position = "0x0", scale = 1 })\nhl.config({ misc = { allow_session_lock_restore = true } })\n' >"$tmp/h.lua"
  WAYLAND_DISPLAY=$parent Hyprland -c "$tmp/h.lua" >"$tmp/h.log" 2>&1 & comp=$!
  for (( i=0; i<30; i++ )); do
    d=$(hyprctl instances -j 2>/dev/null || echo '[]')
    inst=$(jq -r --argjson p "$comp" '.[]|select(.pid==$p)|.instance' <<<"$d")
    sock=$(jq -r --argjson p "$comp" '.[]|select(.pid==$p)|.wl_socket' <<<"$d")
    [[ -n $inst && -n $sock ]] && break; sleep 0.3
  done
  [[ -n ${inst:-} && -n ${sock:-} ]] || fail "nested compositor did not start"
  export HYPRLAND_INSTANCE_SIGNATURE=$inst WAYLAND_DISPLAY=$sock
  "$root/port/launch" --standalone >>"$tmp/qs.log" 2>&1 & shell=$!
  timeout 30 bash -c "until '$root/port/omarchy-ipc' ping >/dev/null 2>&1; do sleep 0.3; done" || fail "shell did not start"
}
secure_within() { timeout "$1" bash -c "until '$root/port/omarchy-ipc' call lock status | jq -e '.locked and .secure' >/dev/null 2>&1; do sleep 0.3; done"; }
stop_session() {
  kill "$shell"; wait "$shell" 2>/dev/null; shell=""
  kill "$comp"; wait "$comp" 2>/dev/null; comp=""
}

# 1. Lock before suspend: the monitor holds a delay inhibitor, and a
# PrepareForSleep(true) line makes it lock.
session 0
sleep 2
(( $(inhibitors) == before + 1 )) || fail "sleep monitor holds no suspend inhibitor"
echo "ok sleep monitor holds a delay inhibitor"
[[ $("$root/port/omarchy-ipc" call lock isLocked) == "false" ]] || fail "locked before suspend was simulated"
PATH=$root/port/bin:$PATH "$root/port/bin/omarchy-system-sleep-monitor" --consume <<<'   boolean true'
secure_within 10 || fail "PrepareForSleep did not lock"
echo "ok PrepareForSleep locks securely"
stop_session
sleep 1
(( $(inhibitors) == before )) || fail "sleep monitor outlived the shell"
pgrep -u "$UID" -f "port/bin/omarchy-system-sleep-monitor" >/dev/null && fail "sleep monitor processes left behind"
echo "ok sleep monitor exits with the shell"

# 2. Idle auto-lock after 5 seconds without input.
session 5
[[ $("$root/port/omarchy-ipc" call lock isLocked) == "false" ]] || fail "locked immediately"
secure_within 20 || { "$root/port/omarchy-ipc" call idle debug >&2; fail "idle did not lock"; }
echo "ok idle locked after its timeout"
echo "Idle test passed"
