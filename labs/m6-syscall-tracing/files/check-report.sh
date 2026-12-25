#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t1-report: report_age_s=<seconds since the report was generated>. NA unless the
# config file is there, m6-report is running and the report's time moves on
# within 6 s.
f=/root/results/m6-report.txt

generated() {
	sed -n 's/^status=ok generated=\([0-9][0-9]*\).*/\1/p' "$f" 2>/dev/null | tail -n1
}

na() {
	echo "$1" >&2
	echo "report_age_s=NA"
	exit 0
}

[ -e /etc/m6/report.conf ] || na "the program has no config file"
pgrep -x m6-report >/dev/null || na "m6-report is not running"
first=$(generated)
[ -n "$first" ] || na "no good report in $f"
i=0
while [ "$i" -lt 6 ]; do
	sleep 1
	now=$(generated)
	if [ -n "$now" ] && [ "$now" -gt "$first" ]; then
		echo "report_age_s=$(($(date +%s) - now))"
		exit 0
	fi
	i=$((i + 1))
done
na "the report is not being rewritten"
