#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t1-hot: hot_function=<name from m7-hot.txt>, only when the recording in m7.perf.data agrees.
v=$(awk -F= '{k = tolower($1); gsub(/[ \t\r]/, "", k)} k == "hot_function" {gsub(/[ \t\r]/, "", $2); v = $2} END {print v}' \
	/root/results/m7-hot.txt 2>/dev/null)
if [ -n "$v" ] && [ "$v" != "$(sh /opt/lab/top-symbol.sh)" ]; then
	echo "hot_function does not match the recording in /root/results/m7.perf.data" >&2
	echo "recorded after changing the program? see 'Recording again' in the lab README" >&2
	v=
fi
printf 'hot_function=%s' "${v:-NA}"
