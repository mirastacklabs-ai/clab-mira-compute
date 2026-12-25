#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# usage: panel-check.sh <lab>   (m4 or m4-load-vs-cpu), with that lab freshly started (fault in place).
# Starts `mira lab panel`, checks its API before and after `lab solution --apply`, then stops the panel.
# The lab is left solved, so MIRA_LAB_HOME must be set and must not be core's own home.
# Env: MIRA (.dev/mira), MIRA_LAB_HOME, CTX or MIRA_DOCKER_CONTEXT, DOCKER (runs jq), PORT (13101).
set -eu
lab=${1:-${LAB:-}}
[ -n "$lab" ] || { echo "usage: panel-check.sh <lab>"; exit 2; }
[ -z "${CTX:-}" ] || export MIRA_DOCKER_CONTEXT="$CTX"
alias=${lab%%-*}
root=$(cd "$(dirname "$0")/.." && pwd)
MIRA=${MIRA:-$root/.dev/mira}
DOCKER=${DOCKER:-docker --context colima}
PORT=${PORT:-13101}
JQ_IMAGE=${JQ_IMAGE:-ghcr.io/jqlang/jq:1.8.1@sha256:4f34c6d23f4b1372ac789752cc955dc67c2ae177eb1b5860b75cdc5091ce6f91}
base=http://127.0.0.1:$PORT

fail() { echo "FAIL: panel-check $alias: $*"; exit 1; }
# shellcheck disable=SC2086 # DOCKER is a command with arguments
jq_() { $DOCKER run --rm -i "$JQ_IMAGE" "$@"; }

tmp=$(mktemp -d)
pid=
cleanup() {
  if [ -n "$pid" ]; then kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true; fi
  rm -rf "$tmp"
}
trap cleanup EXIT
trap 'exit 1' INT TERM

# call METHOD PATH: keeps the body for the leak scan, sets $code and $body.
n=0
call() {
  n=$((n + 1))
  body=$tmp/body$n.json
  code=$(curl -sS -m 900 -o "$body" -w '%{http_code}' -X "$1" \
    -H "Origin: $base" -H 'Content-Type: application/json' "$base$2") || fail "$1 $2: no answer"
}
expect200() {
  [ "$code" = 200 ] || { echo "body: $(head -c 500 "$body")"; fail "$1 returned $code"; }
}

# `solution --apply` rewrites progress: never in the learner's own home.
real() { (cd "$1" 2>/dev/null && pwd -P) || printf '%s\n' "${1%/}"; }
[ -n "${MIRA_LAB_HOME:-}" ] || fail "MIRA_LAB_HOME is unset: use a scratch home"
user_home=$(real "$HOME")
case $(real "$MIRA_LAB_HOME") in
  "$user_home/.mira-lab" | "$user_home/.mira") fail "MIRA_LAB_HOME is the default home: use a scratch home" ;;
esac

# A panel already on the port would answer for another lab.
if curl -s -m 2 -o /dev/null "$base/"; then fail "port $PORT is in use"; fi
"$MIRA" lab panel --no-open --port "$PORT" >"$tmp/panel.log" 2>&1 &
pid=$!
i=0
until curl -s -m 2 -o /dev/null "$base/"; do
  i=$((i + 1))
  if ! kill -0 "$pid" 2>/dev/null || [ "$i" -ge 30 ]; then cat "$tmp/panel.log"; fail "the panel did not start"; fi
  sleep 1
done

call GET /api/status
expect200 /api/status
status=$body
id=$(jq_ -r '.lab' <"$status")
case $id in "$alias"-*) ;; *) fail "the running lab is $id" ;; esac
call GET /api/course
expect200 /api/course

tasks=$(jq_ -r '.tasks[].id' <"$status")
first_task=$(jq_ -r '.tasks[0].id' <"$status")
check=$(jq_ -r '.tasks[0].checks[0].id' <"$status")

call POST "/api/check?task=$first_task"
expect200 "check $first_task"
grep -q '"all_pass":false' "$body" || { cat "$body"; fail "$first_task passes before the fix"; }

call POST "/api/hint?check=$check"
expect200 "hint $check"
[ -n "$(jq_ -r '.text // empty' <"$body")" ] || fail "empty hint for $check"
call GET /api/status
expect200 /api/status
# shellcheck disable=SC2016 # a literal $ for jq
hints=$(jq_ -r --arg c "$check" '.tasks[].checks[] | select(.id == $c) | .hints' <"$body")
[ "$hints" = 1 ] || fail "$check shows $hints revealed hints, want 1"

# The leak scan covers what the panel serves before the lab is solved: afterwards a check shows the value the
# learner found, which is an answer token by design.
tokens=$root/tools/leak-tokens.txt
if [ -f "$tokens" ]; then
  grep -v -e '^$' -e '^#' "$tokens" >"$tmp/tokens" || true
  if [ -s "$tmp/tokens" ] && grep -h -o -F -f "$tmp/tokens" "$tmp"/body*.json >"$tmp/leaks"; then
    sort -u "$tmp/leaks"
    # Where each one sits, to tell an answer in served text from a check's own expectation.
    while IFS= read -r t; do grep -h -o -E ".{0,120}" "$tmp"/body*.json | grep -F -e "$t" | head -n 3; done <"$tmp/tokens"
    fail "panel JSON holds answer tokens"
  fi
  leak=clean
else
  leak="skipped (no tools/leak-tokens.txt)"
fi
"$MIRA" lab solution --apply --yes >"$tmp/apply.log" 2>&1 || { cat "$tmp/apply.log"; fail "solution --apply"; }
for task in $tasks; do
  i=0
  while :; do
    call POST "/api/check?task=$task"
    expect200 "check $task"
    grep -q '"all_pass":true' "$body" && break
    i=$((i + 1))
    [ "$i" -lt 6 ] || { cat "$body"; fail "$task fails after the fix"; }
    sleep 5
  done
done
call GET /api/status
expect200 /api/status

echo "OK: panel-check $alias: status, course, check and hint pass; leak scan $leak"
