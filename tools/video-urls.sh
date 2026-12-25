#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# usage: video-urls.sh <lab>   Prints the URLs to open for a recording of the running lab.
# Env: MIRA (.dev/mira), MIRA_LAB_HOME, CTX or MIRA_DOCKER_CONTEXT, DOCKER (runs jq), PANEL_PORT (13100).
set -eu
lab=${1:-${LAB:-}}
[ -n "$lab" ] || { echo "usage: video-urls.sh <lab>"; exit 2; }
[ -z "${CTX:-}" ] || export MIRA_DOCKER_CONTEXT="$CTX"
alias=${lab%%-*}
root=$(cd "$(dirname "$0")/.." && pwd)
MIRA=${MIRA:-$root/.dev/mira}
DOCKER=${DOCKER:-docker --context colima}
PANEL_PORT=${PANEL_PORT:-13100}
JQ_IMAGE=${JQ_IMAGE:-ghcr.io/jqlang/jq:1.8.1@sha256:4f34c6d23f4b1372ac789752cc955dc67c2ae177eb1b5860b75cdc5091ce6f91}

fail() { echo "FAIL: video-urls $alias: $*"; exit 1; }
status=$("$MIRA" lab status --json) || fail "no running lab"
# shellcheck disable=SC2086 # DOCKER is a command with arguments
jq_() { $DOCKER run --rm -i "$JQ_IMAGE" "$@"; }
id=$(printf '%s' "$status" | jq_ -r '.lab // empty')
url=$(printf '%s' "$status" | jq_ -r '.grafana_url // empty')
case $id in "$alias"-*) ;; *) fail "the running lab is $id" ;; esac
query='kiosk&theme=light&refresh=5s&from=now-10m&to=now'
# The container panels show only the lab node: its id is the board's container variable.
context=$(printf '%s' "$status" | jq_ -r '.context // empty')
cid=$(docker --context "${context:-${MIRA_DOCKER_CONTEXT:-default}}" ps -q \
  --filter "name=^clab-mira-compute-$id-node\$") || cid=
[ -z "$cid" ] || query="$query&var-container=$cid"
printf 'panel=http://127.0.0.1:%s/\n' "$PANEL_PORT"
[ -n "$url" ] || { echo "no boards: lab $id runs without telemetry"; exit 0; }
printf 'overview=%s/d/compute-overview?%s\n' "$url" "$query"
printf 'board=%s/d/compute-%s?%s\n' "$url" "$alias" "$query"
