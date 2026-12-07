#!/bin/bash
# port/bin/systemctl (camera units → OpenRC user services) with stand-in rc-service/rc-update,
# using the exact calls omarchy-camera-tuning and omarchy-camera-guard make.
set -uo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }

mkdir -p "$tmp/bin" "$tmp/state"
cat >"$tmp/bin/rc-service" <<'EOF'
#!/bin/bash
[[ $1 == --user ]] || exit 9
svc=$2 action=$3
echo "rc-service $svc $action" >>"$STATE/log"
case $action in
  status) [[ -f $STATE/started-$svc ]] ;;
  start | restart) [[ -f $XDG_CONFIG_HOME/rc/init.d/$svc ]] && touch "$STATE/started-$svc" ;;
  stop) rm -f "$STATE/started-$svc" ;;
esac
EOF
cat >"$tmp/bin/rc-update" <<'EOF'
#!/bin/bash
[[ $1 == --user ]] || exit 9
case $2 in
  add) echo "$3" >>"$STATE/default" ;;
  del) grep -vx "$3" "$STATE/default" >"$STATE/default.new" 2>/dev/null; mv -f "$STATE/default.new" "$STATE/default" ;;
  show) [[ -f $STATE/default ]] && sed 's/$/ | default/' "$STATE/default" ;;
esac
exit 0
EOF
chmod +x "$tmp/bin"/*
export STATE=$tmp/state XDG_CONFIG_HOME=$tmp/config PATH=$tmp/bin:$PATH
sc=$root/port/bin/systemctl
relay=omarchy-camera-relay.service guard=omarchy-camera-guard.service

[[ $("$sc" --user is-active "$relay") == inactive ]] || fail "inactive before install"
[[ $("$sc" --user is-enabled "$relay") == disabled ]] || fail "disabled before install"
"$sc" --user is-active --quiet "$relay" && fail "--quiet is-active must fail when stopped"
[[ -z $("$sc" --user is-active --quiet "$relay") ]] || fail "--quiet must print nothing"

# omarchy-camera-tuning on
"$sc" --user daemon-reload || fail "daemon-reload"
"$sc" --user enable "$relay" "$guard" || fail "enable"
"$sc" --user reset-failed "$relay" || fail "reset-failed"
"$sc" --user restart "$relay" || fail "restart relay"
for s in omarchy-camera-relay omarchy-camera-guard; do
  f=$XDG_CONFIG_HOME/rc/init.d/$s
  [[ -x $f ]] || fail "$s script not installed"
  grep -q "^command=\"$root/port/bin/$s\"$" "$f" || fail "$s command path: $(grep ^command= "$f")"
  grep -q '@PORT_BIN@' "$f" && fail "$s left a placeholder"
done
[[ $("$sc" --user is-active "$relay") == active ]] || fail "active after restart"
[[ $("$sc" --user is-enabled "$relay") == enabled ]] || fail "enabled after enable"
"$sc" --user is-active --quiet "$relay" && "$sc" --user is-enabled --quiet "$relay" || fail "quiet checks after enable"
"$sc" --user try-restart "$guard" || fail "try-restart of a stopped unit is not an error"
grep -q 'rc-service omarchy-camera-guard restart' "$STATE/log" && fail "try-restart restarted a stopped unit"
[[ $("$sc" --user show -p MainPID --value "$relay") == 0 ]] || fail "MainPID without a supervisor is 0"

# omarchy-camera-tuning off
"$sc" --user disable --now "$guard" "$relay" || fail "disable --now"
[[ -e $XDG_CONFIG_HOME/rc/init.d/omarchy-camera-relay ]] && fail "relay script left behind"
[[ $("$sc" --user is-active "$relay") == inactive ]] || fail "inactive after disable --now"
[[ $("$sc" --user is-enabled "$relay") == disabled ]] || fail "disabled after disable"

# Anything outside the camera units is refused, as a missing systemctl would be.
"$sc" --user restart pipewire.service 2>/dev/null && fail "other units must be refused"
"$sc" start sshd 2>/dev/null && fail "system mode must be refused"
"$sc" --user enable wireplumber.service 2>/dev/null && fail "enabling wireplumber must be refused"

bash -n "$root/port/openrc/omarchy-camera-relay" || fail "relay openrc script syntax"
bash -n "$root/port/openrc/omarchy-camera-guard" || fail "guard openrc script syntax"
echo "camera-systemctl-test: passed"
