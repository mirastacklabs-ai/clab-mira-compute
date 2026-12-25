#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t1-flame: flame_ok=1 when the saved flame graph is an SVG drawn by flamegraph.pl that agrees
# with the recording in m7.perf.data.
f=/root/results/m7-flame.svg
ok=0
if [ -r "$f" ]; then
	if [ "$(wc -c <"$f")" -gt 1024 ] && head -n1 "$f" | grep -qE '^<(\?xml|svg)' && grep -qE '<title>normalize_key \([0-9,]+ samples' "$f" &&
		[ "$(sh /opt/lab/top-symbol.sh)" = normalize_key ]; then
		ok=1
	fi
else
	echo "no $f yet" >&2
fi
printf 'flame_ok=%s' "$ok"
