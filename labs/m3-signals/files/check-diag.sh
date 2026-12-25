#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t1-diag: diag_ok=1 when the saved diagnosis names the ignored signal and the script
# that ignored it.
f=/root/results/m3-diagnosis.txt
ok=0
if [ -r "$f" ]; then
	ok=$(tr -d '\r' <"$f" | awk '
		{
			eq = index($0, "=")
			if (!eq) next
			k = tolower(substr($0, 1, eq - 1))
			gsub(/[ \t]/, "", k)
			v[k] = toupper(substr($0, eq + 1))
		}
		END { print (v["ignored"] ~ /TERM|15/ && v["culprit"] ~ /M3-RUN/) ? 1 : 0 }')
else
	echo "no $f yet" >&2
fi
printf 'diag_ok=%s' "$ok"
