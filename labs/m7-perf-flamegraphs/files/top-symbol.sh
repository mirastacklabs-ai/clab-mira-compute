#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Prints the symbol with the most self time of m7-index in the learner's recording.
data=/root/results/m7.perf.data
[ -r "$data" ] || { echo "no $data yet" >&2; exit 0; }
perf report -i "$data" --stdio --no-children -g none 2>/dev/null |
	awk '$1 ~ /^[0-9.]+%$/ {if ($2 == "m7-index") print $NF; exit}'
