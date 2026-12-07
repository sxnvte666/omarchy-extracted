#!/bin/bash
# port/bin/omarchy-reminder with stand-in at/atq/atrm and notifications: set, list, fire, clear.
set -uo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }

mkdir -p "$tmp/bin" "$tmp/jobs" "$tmp/run"
cat >"$tmp/bin/at" <<'EOF'
#!/bin/bash
n=$(( $(ls "$JOBS" | wc -l) + 1 )); cat >"$JOBS/$n"; echo "$*" >"$JOBS/$n.args"
echo "job $n at Mon Dec  7 14:30:00 2026" >&2
EOF
cat >"$tmp/bin/atq" <<'EOF'
#!/bin/bash
shopt -s nullglob
for f in "$JOBS"/*; do [[ $f == *.args ]] || printf '%s\tMon Dec  7 14:30:00 2026 r user\n' "${f##*/}"; done
EOF
cat >"$tmp/bin/atrm" <<'EOF'
#!/bin/bash
rm -f "$JOBS/$1" "$JOBS/$1.args"
EOF
printf '#!/bin/bash\nprintf "%%s\\n" "$*" >>"$NOTES"\n' >"$tmp/bin/omarchy-notification-send"
printf '#!/bin/bash\nexit 0\n' >"$tmp/bin/omarchy-shell"
chmod +x "$tmp/bin"/*
export JOBS=$tmp/jobs NOTES=$tmp/notes XDG_RUNTIME_DIR=$tmp/run OMARCHY_PATH=$root
export PATH=$tmp/bin:$root/port/bin:$PATH
rem=$root/port/bin/omarchy-reminder

"$rem" 5 "tea's ready; \$HOME stays literal" || fail "set exited $?"
[[ $(cat "$JOBS/1.args") == "-q r now + 5 minutes" ]] || fail "at args: $(cat "$JOBS/1.args")"
json=$("$rem" show --json) || fail "show --json exited $?"
[[ $(jq -r .count <<<"$json") == 1 ]] || fail "count: $json"
[[ $(jq -r '.reminders[0].label' <<<"$json") == "tea's ready; \$HOME stays literal" ]] || fail "label: $json"
[[ $(jq -r '.reminders[0].minutes' <<<"$json") == 5 ]] || fail "minutes: $json"
remaining=$(jq -r '.reminders[0].remainingSeconds' <<<"$json")
(( remaining > 290 && remaining <= 300 )) || fail "remaining: $remaining"

# Fire the job as atd would (sh), then drop it from the queue as atd does.
: >"$NOTES"
sh "$JOBS/1" || fail "job script exited $?"
grep -qF "tea's ready; \$HOME stays literal" "$NOTES" || fail "fired notification: $(cat "$NOTES")"
compgen -G "$XDG_RUNTIME_DIR/omarchy-reminders/*" >/dev/null && fail "fired job left files: $(ls "$XDG_RUNTIME_DIR/omarchy-reminders")"
rm -f "$JOBS/1" "$JOBS/1.args"
[[ $("$rem" show --json | jq -r .count) == 0 ]] || fail "count after firing"

"$rem" 10 || fail "second set exited $?"
"$rem" 15 later || fail "third set exited $?"
[[ $("$rem" show --json | jq -r .count) == 2 ]] || fail "count before clear"
"$rem" clear || fail "clear exited $?"
[[ -z $(atq) ]] || fail "clear left jobs: $(atq)"
[[ $("$rem" show --json | jq -r .count) == 0 ]] || fail "count after clear"
compgen -G "$XDG_RUNTIME_DIR/omarchy-reminders/*" >/dev/null && fail "clear left files"

echo "reminder-test: passed"
