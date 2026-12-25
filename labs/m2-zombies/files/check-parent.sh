#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t1-parent: parent_ok=1 when the saved parent is an m2-spawner that ran here and
# the saved zombie is its child. Once the parent is gone, only the PID order is left.
f=/root/results/m2-parent.txt
log=/run/m2/pids.log

# value of key $1 (case-insensitive, surrounding spaces ignored) in $f
get() {
	awk -F= -v k="$1" '{ key = tolower($1); gsub(/[ \t\r]/, "", key); gsub(/[ \t\r]/, "", $2) }
		key == k { v = $2 } END { print v }' "$f"
}

ok=0
if [ -r "$f" ] && [ -r "$log" ]; then
	pid=$(get parent_pid)
	case "$pid" in
	'' | *[!0-9]*) echo "parent_pid must be a number" >&2 ;;
	*)
		if [ "$(get parent_comm)" = m2-spawner ] && grep -qx "pid=$pid" "$log"; then
			z=$(get zombie_pid)
			case "$z" in '' | *[!0-9]*) z=0 ;; esac
			if [ "$(cat "/proc/$pid/comm" 2>/dev/null)" = m2-spawner ]; then
				if grep -q '^State:[[:space:]]*Z' "/proc/$z/status" 2>/dev/null &&
					[ "$(awk '/^PPid:/ {print $2}' "/proc/$z/status")" = "$pid" ]; then
					ok=1
				fi
			elif [ "$z" -gt "$pid" ]; then
				ok=1
			fi
		fi
		;;
	esac
else
	echo "no $f or $log yet" >&2
fi
printf 'parent_ok=%s' "$ok"
