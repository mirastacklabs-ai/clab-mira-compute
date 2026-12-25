#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-dstate: the highest number of D-state tasks in this container, 3 samples 1 s apart.
max=0
for i in 1 2 3; do
	[ "$i" -eq 1 ] || sleep 1
	n=$(ps -eo stat= | awk '/^D/ {n++} END {print n + 0}')
	[ "$n" -le "$max" ] || max=$n
done
printf 'dstate_max=%s' "$max"
