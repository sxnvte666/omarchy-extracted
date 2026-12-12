#!/bin/bash
# omarchy-shell (port/omarchy-ipc linked under that name) against a stub shell socket in a scratch
# XDG_RUNTIME_DIR: socket name, forwarded request, summon/toggle default argument, -q, no shell.
# qs is stubbed, so the fallback can never reach a real shell.
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)
tmp=$(mktemp -d)
pids=()
trap 'kill "${pids[@]}" 2>/dev/null || true; rm -rf "$tmp"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }
command -v socat >/dev/null || fail "socat is needed"

mkdir -p "$tmp/bin" "$tmp/run"
ln -s "$root/port/omarchy-ipc" "$tmp/bin/omarchy-shell"
printf '#!/bin/sh\necho "qs $*" >>"%s/qs.log"\nexit 1\n' "$tmp" >"$tmp/bin/qs"
cat >"$tmp/reply" <<EOF
#!/bin/bash
IFS= read -r -d \$'\x1e' req
printf '%s\n' "\${req//\$'\x1f'/ }" >>"$tmp/requests"
printf 'OK\x1fpong\x1e'
EOF
chmod +x "$tmp/bin/qs" "$tmp/reply"
unset OMARCHY_PATH
export PATH=$tmp/bin:$PATH XDG_RUNTIME_DIR=$tmp/run WAYLAND_DISPLAY=wayland-9
socat UNIX-LISTEN:"$tmp/run/wayland-9",fork /dev/null 2>/dev/null & pids+=($!)

# The shell's own name for it (shell/shell.qml ipcSocketPath).
id=$(printf '%s\n%s' "$root/shell" wayland-9 | md5sum)
sock=$tmp/run/omarchy-shell-${id:0:16}.sock
socat UNIX-LISTEN:"$sock",fork EXEC:"$tmp/reply" 2>/dev/null & pids+=($!)
timeout 5 bash -c "until [[ -S $sock && -S $tmp/run/wayland-9 ]]; do sleep 0.1; done"

[[ $(omarchy-shell shell ping) == pong ]] || fail "ping reply"
omarchy-shell -q shell toggle omarchy.menu >/dev/null
omarchy-shell expose toggle >/dev/null
[[ $(cat "$tmp/requests") == $'shell ping\nshell toggle omarchy.menu {}\nexpose toggle' ]] ||
  fail "requests: $(cat "$tmp/requests")"
[[ ! -e $tmp/qs.log ]] || fail "fell back to qs ipc with a shell socket"

kill "${pids[1]}"; rm -f "$sock"
out=$(omarchy-shell -q shell ping 2>&1) || fail "-q without a shell must exit 0"
[[ -z $out ]] || fail "-q printed: $out"
if out=$(omarchy-shell shell ping 2>&1); then fail "no shell must exit 1"; fi
[[ $out == "omarchy-shell is not running" ]] || fail "no shell: $out"
grep -qF "qs ipc -n -p $root/shell call -- shell ping" "$tmp/qs.log" || fail "qs fallback args"

# omarchy-ipc keeps its own commands.
[[ $("$root/port/omarchy-ipc" --help) == Usage:* ]] || fail "omarchy-ipc help"
echo "omarchy-shell-test: passed"
