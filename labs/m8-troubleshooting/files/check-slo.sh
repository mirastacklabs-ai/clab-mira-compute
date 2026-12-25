#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
f=/run/m8/slo
v=NA
if [ -r "$f" ] && [ $(($(date +%s) - $(stat -c %Y "$f"))) -le 5 ]; then
	v=$(awk '{
		for (i = 1; i <= NF; i++) { split($i, a, "="); s[a[1]] = a[2] }
	}
	END { print (s["window_s"] == 300) ? s["good_pct"] : "NA" }' "$f")
else
	echo "no fresh $f: is the SLO monitor running?" >&2
fi
printf 'slo_good_pct=%s' "${v:-NA}"
