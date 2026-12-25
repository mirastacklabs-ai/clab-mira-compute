#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t1-cause: cause_ok=1 when the saved file names the state, what it means and the
# parent of the stuck tasks.
f=/root/results/m4-cause.txt
ok=0
if [ -r "$f" ]; then
	ok=$(tr -d '\r' <"$f" | awk '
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
			print ok ? 1 : 0
		}')
else
	echo "no $f yet" >&2
fi
printf 'cause_ok=%s' "$ok"
