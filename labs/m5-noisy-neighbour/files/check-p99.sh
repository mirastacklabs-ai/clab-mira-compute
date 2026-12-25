#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
f=/run/m5/stats
v=NA
if pgrep -x m5-api >/dev/null && [ -r "$f" ]; then
	old=$(stat -c %i "$f")
	i=0
	while [ "$(stat -c %i "$f")" = "$old" ] && [ "$i" -lt 20 ]; do
		sleep 0.2
		i=$((i + 1))
	done
	if [ "$i" -lt 20 ]; then
		v=$(awk -v now="$(date +%s)" '{
			for (i = 1; i <= NF; i++) { split($i, a, "="); s[a[1]] = a[2] }
		}
		END { print (s["p99_stretch"] != "" && now - s["ts"] <= 5 && s["n"] >= 500) ? s["p99_stretch"] : "NA" }' "$f")
	fi
else
	echo "m5-api is not running or there is no $f" >&2
fi
printf 'p99_stretch=%s' "${v:-NA}"
