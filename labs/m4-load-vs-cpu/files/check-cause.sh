#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t1-cause: cause_ok=1 when the saved file names the state, what it means, the
# parent of the stuck tasks and the PID of one worker of this run.
f=/root/results/m4-cause.txt
log=/var/log/m4-flusher.log
ok=0
if [ -r "$f" ]; then
	pid=$(tr -d '\r' <"$f" | awk '
		{
			eq = index($0, "=")
			if (!eq) next
			k = tolower(substr($0, 1, eq - 1))
			v = substr($0, eq + 1)
			gsub(/[ \t]/, "", k)
			gsub(/^[ \t]+|[ \t]+$/, "", v)
			val[k] = v
		}
		END {
			ok = val["state"] == "D" && tolower(val["meaning"]) ~ /uninterruptible/ && val["parent"] == "m4-flusher"
			if (ok && val["pid"] ~ /^[0-9]+$/) print val["pid"]
		}')
	# The PID ties the answer to the live system: a copied answer cannot know it.
	if [ -n "$pid" ] && grep -qx "worker $pid started" "$log" 2>/dev/null; then
		ok=1
	fi
else
	echo "no $f yet" >&2
fi
printf 'cause_ok=%s' "$ok"
