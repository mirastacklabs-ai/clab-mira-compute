#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Drive `mira mcp` through a fixed tutor session on m1: no model needed.
# Env: MIRA (mira binary), CTX (docker context; empty = colima-mira-lab on macOS, else the current one), MIRA_LAB_HOME (under $HOME), MIRA_GRAFANA_PORT (optional).
# Prints "PASS tutor-smoke" or "FAIL <step>: <response>". A watchdog ends a session that runs over 120 s.
# It takes no slot on the lab VM: on a shared VM, take one before a local run.
set -u
# A write to a dead mira mcp must reach fail(), not end the script.
trap '' PIPE

ROOT=$(cd "$(dirname "$0")/.." && pwd)
MIRA=${MIRA:-$ROOT/.dev/mira}
CTX=${CTX:-}
[ -n "$CTX" ] || [ "$(uname -s)" != Darwin ] || CTX=colima-mira-lab
export MIRA_LAB_HOME="${MIRA_LAB_HOME:-$ROOT/.dev/tutor-smoke-home}"
[ -z "$CTX" ] || export MIRA_DOCKER_CONTEXT="$CTX"
NAME=tutor-smoke
cd "$ROOT" || exit 1

work=$(mktemp -d "${TMPDIR:-/tmp}/tutor-smoke.XXXXXX") || exit 1
pid=""
wd=""
started=0
id=0
resp=""

cleanup() {
  exec 3>&- 4<&-
  if [ -n "$wd" ]; then kill "$wd" 2>/dev/null; wait "$wd" 2>/dev/null; fi
  if [ -n "$pid" ]; then kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null; fi
  if [ "$started" = 1 ]; then
    "$MIRA" lab stop --force >"$work/stop.log" 2>&1 || { echo "cleanup: lab stop failed:"; cat "$work/stop.log"; }
  fi
  rm -rf "$work"
}
trap cleanup EXIT
trap 'exit 1' INT TERM

fail() {
  printf 'FAIL %s: %s\n' "$1" "$2"
  if [ -s "$work/mcp.log" ]; then echo "--- mira mcp stderr:"; tail -n 20 "$work/mcp.log"; fi
  exit 1
}

# watchdog <seconds>: kill mira mcp when the time is up. Sleeps in steps of 1 s, so none outlives the script.
watchdog() {
  t=0
  while [ "$t" -lt "$1" ]; do
    sleep 1
    t=$((t + 1))
    kill -0 "$pid" 2>/dev/null || return 0
  done
  printf 'FAIL watchdog: mira mcp still running after %s s\n' "$1"
  kill "$pid" 2>/dev/null
}

# rpc <step> <method> <params>: send a request and read until its response; other messages are skipped.
rpc() {
  id=$((id + 1))
  printf '{"jsonrpc":"2.0","id":%s,"method":"%s","params":%s}\n' "$id" "$2" "$3" >&3 || fail "$1" "cannot write to mira mcp"
  while IFS= read -r resp <&4; do
    case $resp in
      *'"id":'"$id"','* | *'"id":'"$id"'}') return 0 ;;
    esac
  done
  fail "$1" "mira mcp closed its output"
}

# call <step> <tool> <arguments>
call() {
  rpc "$1" tools/call "{\"name\":\"$2\",\"arguments\":$3}"
}

ok() {
  case $resp in
    *'"error":{'* | *'"isError":true'*) fail "$1" "$resp" ;;
  esac
}

has() {
  case $resp in
    *"$2"*) ;;
    *) fail "$1" "no '$2' in: $resp" ;;
  esac
}

"$MIRA" course check ./ >"$work/check.log" 2>&1 || fail course-check "$(cat "$work/check.log")"
grep -q 'teacher yes, allowlist 9' "$work/check.log" || fail course-check "no 'teacher yes, allowlist 9' in: $(cat "$work/check.log")"
"$MIRA" course add ./ >"$work/add.log" 2>&1 || fail course-add "$(cat "$work/add.log")"

mkfifo "$work/in" "$work/out" || fail setup "mkfifo"
"$MIRA" mcp --course compute ${CTX:+--context "$CTX"} <"$work/in" >"$work/out" 2>"$work/mcp.log" &
pid=$!
# Same order as the redirections above, or both sides block.
exec 3>"$work/in" 4<"$work/out"
watchdog 120 3>&- 4<&- &
wd=$!

rpc initialize initialize '{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"tutor-smoke","version":"1"}}'
ok initialize
has initialize 'This course: Linux Compute'
printf '{"jsonrpc":"2.0","method":"notifications/initialized"}\n' >&3

call course_status course_status '{}'
ok course_status
for n in 1 2 3 4 5 6 7 8; do has course_status "m$n-"; done

for n in 1 2 3 4 5 6 7 8; do
  call "lab_info-m$n" lab_info "{\"lab\":\"m$n\",\"part\":\"teacher\"}"
  ok "lab_info-m$n"
  has "lab_info-m$n" '## Sim pitfalls'
done

# Set first: a start that fails half way still needs the stop.
started=1
call start_lab start_lab "{\"lab\":\"m1\",\"name\":\"$NAME\"}"
ok start_lab
has start_lab "exec -it clab-$NAME-node bash"

call show-ps show '{"node":"node","cmd":"ps -ef"}'
ok show-ps
has show-ps 'm1-'
call show-status show '{"node":"node","cmd":"cat /proc/1/status"}'
ok show-status
has show-status 'Name:\ttini'

call show-kill show '{"node":"node","cmd":"kill 1"}'
has show-kill '"isError":true'
has show-kill 'read-only commands only'

call stop_lab stop_lab '{}'
ok stop_lab
started=0

echo "PASS tutor-smoke"
