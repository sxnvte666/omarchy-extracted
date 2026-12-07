#!/bin/bash
# Nested check that a shell killed while locked leaves Hyprland locked, and a
# restarted shell re-acquires the lock. Needs no password. Stop any other
# Quickshell first (your previous shell too): while one runs, upstream's stranded-lock check
# deliberately waits instead of taking over its lock.
set -uo pipefail
if [[ ${OMARCHY_TEST_BUS:-} != "1" ]]; then
  exec dbus-run-session -- env OMARCHY_TEST_BUS=1 "$0" "$@"
fi
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)
tmp=$(mktemp -d); parent=$WAYLAND_DISPLAY; shell=""
unset HYPRLAND_INSTANCE_SIGNATURE DISPLAY
export AQ_BACKENDS=wayland OMARCHY_PATH=$root PATH=$root/port/bin:/usr/bin:/bin QS_DISABLE_FILE_WATCHER=1
export OMARCHY_PORT_CONFIG=$tmp/shell.json
jq '.disabledPlugins |= (map(select(. != "omarchy.lock")) + ["omarchy.clipboard", "omarchy.polkit"] | unique)' "$root/port/session.json" >"$OMARCHY_PORT_CONFIG"
printf 'hl.monitor({ output = "", mode = "1280x720@60", position = "0x0", scale = 1 })\nhl.config({ misc = { allow_session_lock_restore = true } })\n' >"$tmp/h.lua"
WAYLAND_DISPLAY=$parent Hyprland -c "$tmp/h.lua" >"$tmp/h.log" 2>&1 & comp=$!
trap '[[ -z $shell ]] || kill $shell 2>/dev/null; kill $comp 2>/dev/null; wait $comp 2>/dev/null; rm -rf "$tmp"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }
for (( i=0; i<30; i++ )); do
  d=$(hyprctl instances -j 2>/dev/null || echo '[]')
  inst=$(jq -r --argjson p "$comp" '.[]|select(.pid==$p)|.instance' <<<"$d")
  sock=$(jq -r --argjson p "$comp" '.[]|select(.pid==$p)|.wl_socket' <<<"$d")
  [[ -n $inst && -n $sock ]] && break; sleep 0.3
done
[[ -n ${inst:-} && -n ${sock:-} ]] || fail "nested compositor did not start"
export HYPRLAND_INSTANCE_SIGNATURE=$inst WAYLAND_DISPLAY=$sock
start() {
  quickshell -n -p "$root/shell" >>"$tmp/qs.log" 2>&1 & shell=$!
  timeout 30 bash -c "until '$root/port/omarchy-ipc' ping >/dev/null 2>&1; do sleep 0.3; done" || fail "shell did not start"
}
secure() { timeout 10 bash -c "until '$root/port/omarchy-ipc' call lock status | jq -e '.locked and .secure' >/dev/null 2>&1; do sleep 0.3; done"; }
start
omarchy-system-lock >/dev/null
secure || fail "lock did not become secure"
kill -KILL "$shell"; wait "$shell" 2>/dev/null; shell=""
sleep 1
omarchy-hyprland-session-locked || fail "session unlocked after the shell was killed"
start
secure || { tail -20 "$tmp/qs.log" >&2; fail "restarted shell did not re-acquire the lock"; }
echo "Lock crash recovery passed"
