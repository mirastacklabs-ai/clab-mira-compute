#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t1-report: report_age_s=<seconds since the report was generated>, NA when there
# is no good report.
f=/root/results/m6-report.txt
gen=
if [ -r "$f" ]; then
	gen=$(sed -n 's/^status=ok generated=\([0-9][0-9]*\).*/\1/p' "$f" | tail -n1)
else
	echo "no $f yet" >&2
fi
if [ -n "$gen" ]; then
	echo "report_age_s=$(($(date +%s) - gen))"
else
	echo "report_age_s=NA"
fi
