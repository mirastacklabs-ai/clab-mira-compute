#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# usage: dash-check.sh <lab>   (m4 or m4-load-vs-cpu), with that lab running with telemetry.
# Every query of the overview board and the lab's board must return a series within 60 s through Grafana.
# Env: MIRA (.dev/mira), MIRA_LAB_HOME, CTX or MIRA_DOCKER_CONTEXT, DOCKER (runs jq), LAB_DOCKER (where the lab runs).
set -eu
lab=${1:-${LAB:-}}
[ -n "$lab" ] || { echo "usage: dash-check.sh <lab>"; exit 2; }
[ -z "${CTX:-}" ] || export MIRA_DOCKER_CONTEXT="$CTX"
alias=${lab%%-*}
root=$(cd "$(dirname "$0")/.." && pwd)
MIRA=${MIRA:-$root/.dev/mira}
DOCKER=${DOCKER:-docker --context colima}
JQ_IMAGE=${JQ_IMAGE:-ghcr.io/jqlang/jq:1.8.1@sha256:4f34c6d23f4b1372ac789752cc955dc67c2ae177eb1b5860b75cdc5091ce6f91}

fail() { echo "FAIL: dash-check $alias: $*"; exit 1; }
# shellcheck disable=SC2086 # DOCKER is a command with arguments
jq_() { $DOCKER run --rm -i "$JQ_IMAGE" "$@"; }

board=$root/dashboards/$alias.json
[ -f "$board" ] || fail "no dashboards/$alias.json"
status=$("$MIRA" lab status --json) || fail "mira lab status failed"
id=$(printf '%s' "$status" | jq_ -r '.lab')
url=$(printf '%s' "$status" | jq_ -r '.grafana_url // empty')
context=$(printf '%s' "$status" | jq_ -r '.context // empty')
if [ -z "$context" ]; then
  context=${MIRA_DOCKER_CONTEXT:-default}
  echo "dash-check $alias: mira lab status gives no context, using $context"
fi
LAB_DOCKER=${LAB_DOCKER:-docker --context $context}
case $id in "$alias"-*) ;; *) fail "the running lab is $id" ;; esac
[ -n "$url" ] || fail "lab $id runs without telemetry"
printf '%s\n' "$url" | grep -Eq '^https?://(127\.0\.0\.1|localhost)(:[0-9]+)?(/[^@]*)?$' ||
  fail "Grafana URL is not loopback: $url"
# shellcheck disable=SC2086
cid=$($LAB_DOCKER ps -q --filter "name=^clab-mira-compute-$id-node\$")
[ -n "$cid" ] || fail "no container clab-mira-compute-$id-node"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for f in "$root/dashboards/00-overview.json" "$board"; do
  uid=$(jq_ -r '.uid' <"$f")
  curl -fsS -m 10 --retry 10 --retry-delay 3 --retry-all-errors -o /dev/null "$url/api/dashboards/uid/$uid" ||
    fail "Grafana has no board $uid"
  # Every panel's queries (rows nest theirs), and each label_values() variable as the query behind it.
  jq_ -r '([.panels[]? | ., .panels[]?] | .[].targets[]?.expr // empty),
    (.templating.list[]?.query | if type == "object" then .query else . end | strings
      | capture("^label_values\\((?<m>.+), *(?<l>[A-Za-z_][A-Za-z0-9_]*)\\)$")
      | "count by (\(.l)) (\(.m))")' <"$f"
done >"$tmp/exprs"
# shellcheck disable=SC2016 # a literal $ for sed
sed "s/\$container/$cid/g" "$tmp/exprs" | sort -u >"$tmp/todo"
[ -s "$tmp/todo" ] || fail "no queries found"

# The lab node's own series must be there too, not only those of the telemetry containers.
printf 'mira_cgroup_cpu_usage_seconds_total{container="%s"}\n' "$cid" >>"$tmp/todo"
total=$(awk 'END {print NR}' "$tmp/todo")

end=$(($(date +%s) + 60))
while :; do
  : >"$tmp/left"
  while IFS= read -r expr; do
    curl -sS -G -m 10 "$url/api/datasources/proxy/uid/mira-vm/api/v1/query" --data-urlencode "query=$expr" \
      >"$tmp/reply" 2>&1 || true
    grep -q '"result":\[{' "$tmp/reply" || printf '%s\n' "$expr" >>"$tmp/left"
  done <"$tmp/todo"
  [ -s "$tmp/left" ] || break
  if [ "$(date +%s)" -ge "$end" ]; then
    echo "no series for:"
    cat "$tmp/left"
    echo "last reply: $(head -c 300 "$tmp/reply")"
    fail "$(awk 'END {print NR}' "$tmp/left") of $total queries empty after 60 s"
  fi
  cp "$tmp/left" "$tmp/todo"
  sleep 3
done
echo "OK: dash-check $alias: all $total queries return data"
