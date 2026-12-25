#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-speedup: speedup = best ns_per_op of the pristine binary / best of the installed one.
CPU=3
[ "$(nproc)" -ge 4 ] || CPU=$(($(nproc) - 1))
orig=/usr/local/lib/mira/m7-index.orig
new=/usr/local/bin/m7-index

ns() { taskset -c "$CPU" "$1" --bench 1 | sed -n 's/^ns_per_op=//p'; }

a1=$(ns "$orig")
b1=$(ns "$new")
a2=$(ns "$orig")
b2=$(ns "$new")
echo "orig ns_per_op: $a1 $a2, installed ns_per_op: $b1 $b2" >&2
echo "$a1 $a2 $b1 $b2" | awk 'NF == 4 && $1 > 0 && $2 > 0 && $3 > 0 && $4 > 0 {
		a = $1 < $2 ? $1 : $2
		b = $3 < $4 ? $3 : $4
		printf "speedup=%.1f", a / b
		done = 1
	}
	END { if (!done) printf "speedup=NA" }'
