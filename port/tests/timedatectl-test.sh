#!/bin/bash
# Checks port/bin/timedatectl (elsewhen's stand-in for systemd's) against this machine.
set -u
shim=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../bin" && pwd)/timedatectl
fail() { echo "FAIL: $*"; exit 1; }

zone=$("$shim" show -p Timezone --value) || fail "show exited $?"
[[ -f /usr/share/zoneinfo/$zone ]] || fail "show printed '$zone', not a zoneinfo file"
list=$("$shim" list-timezones) || fail "list-timezones exited $?"
grep -qx UTC <<<"$list" || fail "list lacks UTC"
grep -qxF "$zone" <<<"$list" || fail "list lacks the local zone $zone"
[[ $(sort -u <<<"$list") == "$list" ]] || fail "list is not sorted and unique"
"$shim" set-timezone UTC 2>/dev/null && fail "set-timezone must be refused"
echo "PASS: zone $zone, $(wc -l <<<"$list") zones"
