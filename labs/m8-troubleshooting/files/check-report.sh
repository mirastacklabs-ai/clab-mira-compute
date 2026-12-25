#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t4-report: the file names what was found, and the monitor saw at least 45 good
# samples in the last 60, so a file written without the fixes does not pass.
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
elif ! sh /opt/lab/check-slo.sh monitor; then
	echo "the SLO monitor is not running" >&2
elif [ "$(tail -n 60 "$ring" 2>/dev/null | grep -c '^1$')" -lt 45 ]; then
	echo "the server is not healthy: see /run/m8/slo.why" >&2
else
	ok=1
fi
printf 'report_ok=%s' "$ok"
