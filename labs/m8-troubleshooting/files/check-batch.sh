#!/bin/sh
# SPDX-License-Identifier: Apache-2.0

ticks() {
	for p in $(pgrep -x m5-batch); do
		cat "/proc/$p/stat" 2>/dev/null
	done | awk '{ t += $14 + $15; n++ } END { if (n) print t }'
}

a=$(ticks)
sleep 2
b=$(ticks)
if [ -n "$a" ] && [ -n "$b" ]; then
	printf 'batch_cpu_ms=%s' $(((b - a) * 1000 / $(getconf CLK_TCK)))
else
	echo "m5-batch is not running" >&2
	printf 'batch_cpu_ms=NA'
fi
