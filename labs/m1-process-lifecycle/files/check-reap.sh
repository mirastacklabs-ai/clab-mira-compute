#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-reap: reap_ok=1 when the saved pid and reaper match a SIGTERM line that the
# workers logged.
f=/root/results/m1-reap.txt
log=/run/m1/reaped.log

# value of key $1 (case-insensitive, surrounding spaces ignored) in $f
get() {
	awk -F= -v k="$1" '{ key = tolower($1); gsub(/[ \t\r]/, "", key); gsub(/[ \t\r]/, "", $2) }
		key == k { v = $2 } END { print v }' "$f"
}

ok=0
if [ -r "$f" ] && [ -r "$log" ]; then
	pid=$(get pid)
	sig=$(get signal)
	reaper=$(get reaper)
	case "$pid:$reaper" in
	*[!0-9:]* | :* | *:) echo "pid and reaper must be numbers" >&2 ;;
	*)
		if [ "$sig" = 15 ] && grep -qE "^reaped pid=$pid signal=15 status=-?[0-9]+ by=$reaper\$" "$log"; then
			ok=1
		fi
		;;
	esac
else
	echo "no $f or $log yet" >&2
fi
echo "reap_ok=$ok"
