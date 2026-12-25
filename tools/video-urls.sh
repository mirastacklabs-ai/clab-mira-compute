#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# usage: video-urls.sh <lab>   Prints the URLs to open for a recording of the running lab.
# Env: MIRA (.dev/mira), MIRA_LAB_HOME, CTX or MIRA_DOCKER_CONTEXT.
set -eu
lab=${1:-${LAB:-}}
[ -n "$lab" ] || { echo "usage: video-urls.sh <lab>"; exit 2; }
[ -z "${CTX:-}" ] || export MIRA_DOCKER_CONTEXT="$CTX"
alias=${lab%%-*}
root=$(cd "$(dirname "$0")/.." && pwd)
MIRA=${MIRA:-$root/.dev/mira}

fail() { echo "FAIL: video-urls $alias: $*"; exit 1; }
status=$("$MIRA" lab status --json) || fail "no running lab"
value() { printf '%s\n' "$status" | sed -n "s/^ *\"$1\": *\"\\([^\"]*\\)\".*/\\1/p" | head -n 1; }
id=$(value lab)
url=$(value grafana_url)
case $id in "$alias"-*) ;; *) fail "the running lab is $id" ;; esac
[ -n "$url" ] || fail "lab $id runs without telemetry"

query='kiosk&theme=light&refresh=5s&from=now-10m&to=now'
printf 'panel=http://127.0.0.1:13100/\n'
printf 'overview=%s/d/compute-overview?%s\n' "$url" "$query"
printf 'board=%s/d/compute-%s?%s\n' "$url" "$alias" "$query"
