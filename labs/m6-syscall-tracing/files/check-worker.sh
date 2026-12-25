#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-diag: worker_ok=1 when the saved diagnosis names futex, a lock-order
# deadlock and at least two blocked threads.
f=/root/results/m6-worker.txt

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
	n=$(get threads_blocked)
	case "$n" in
	'' | *[!0-9]*) n=0 ;;
	esac
	if [ "$(get blocking_syscall)" = futex ] && [ "$n" -ge 2 ] &&
		get cause | grep -qiE 'deadlock|lock order|lock-order'; then
		ok=1
	fi
else
	echo "no $f yet" >&2
fi
echo "worker_ok=$ok"
