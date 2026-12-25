#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t1-diag: diag_ok=1 when the saved syscall, errno and path are what m6-report
# repeats. arm64 has no open, so both names count.
f=/root/results/m6-report-diag.txt

# value of key $1 (case-insensitive, surrounding spaces ignored) in $f
get() {
	awk -v k="$1" '{
		eq = index($0, "="); if (!eq) next
		key = tolower(substr($0, 1, eq - 1)); gsub(/[ \t\r]/, "", key)
		val = substr($0, eq + 1); gsub(/^[ \t]+|[ \t\r]+$/, "", val)
		if (key == k) v = val
	} END { print v }' "$f"
}

ok=0
if [ -r "$f" ]; then
	case "$(get blocking_syscall)" in
	open | openat)
		if [ "$(get errno)" = ENOENT ] && [ "$(get path)" = /etc/m6/report.conf ]; then
			ok=1
		fi
		;;
	esac
else
	echo "no $f yet" >&2
fi
echo "diag_ok=$ok"
