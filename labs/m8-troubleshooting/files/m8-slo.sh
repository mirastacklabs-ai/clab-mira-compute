#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# SLO monitor: one sample a second, the last 300 kept.
ring=/run/m8/slo.ring
out=/run/m8/slo

api_ok() {
	awk -v now="$(date +%s)" '{
		for (i = 1; i <= NF; i++) { split($i, a, "="); s[a[1]] = a[2] }
	}
	END { exit !(s["p99_stretch"] != "" && now - s["ts"] <= 5 && s["p99_stretch"] + 0 <= 1.5) }' /run/m5/stats 2>/dev/null
}

# a dead process counts once it is 2 s old, so one collected on the parent's next pass does not
table_ok() {
	ps -eo stat=,etimes= | awk '$1 ~ /^Z/ && $2 >= 2 {c++} END {exit c > 0}'
}

stop_ok() {
	p=$(pgrep -o -x m3-svc) || return 1
	m=$(awk '/^SigIgn:/ {print $2}' "/proc/$p/status" 2>/dev/null)
	[ -n "$m" ] && [ $(((0x$m >> 14) & 1)) -eq 0 ]
}

mkdir -p /run/m8
: >"$ring"
while :; do
	v=0
	api_ok && table_ok && stop_ok && v=1
	echo "$v" >>"$ring"
	tail -n 300 "$ring" >"$ring.tmp" && mv "$ring.tmp" "$ring"
	awk '{ n++; g += $1 } END { if (n) printf "window_s=%d good_pct=%.1f\n", n, 100 * g / n }' "$ring" >"$out.tmp" &&
		mv "$out.tmp" "$out"
	# sleep to the next full second, so 300 samples are 300 s
	sleep "$(date +%N | awk '{ printf "%.3f", 1 - $1 / 1000000000 }')"
done
