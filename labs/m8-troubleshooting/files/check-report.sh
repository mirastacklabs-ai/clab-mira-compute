#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t4-report: the file names what was found, and the SLO samples of the last
# 10 s are good, so a file written without the fixes does not pass.
f=/root/results/m8-incident.txt
ring=/run/m8/slo.ring
ok=0

has() {
	grep -qiE "$1" "$f"
}

if [ ! -r "$f" ]; then
	echo "no $f yet" >&2
elif ! { has 'zombie' && has 'sigterm|(^|[^a-z])term([^a-z]|$)' && has 'weight|cgroup|batch'; }; then
	echo "$f does not name all three causes yet" >&2
elif [ $(($(date +%s) - $(stat -c %Y "$ring" 2>/dev/null || echo 0))) -gt 5 ] ||
	[ "$(tail -n 10 "$ring" | grep -c '^1$')" -lt 8 ]; then
	echo "the server is not healthy now: see /run/m8/slo" >&2
else
	ok=1
fi
printf 'report_ok=%s' "$ok"
