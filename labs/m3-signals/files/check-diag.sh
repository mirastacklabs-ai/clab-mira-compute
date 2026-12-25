#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
f=/root/results/m3-diagnosis.txt
ok=0

norm() {
	printf '%s' "$1" | tr 'A-F' 'a-f' | tr -d ' \t' | sed 's/^0x//; s/^0*//'
}

if [ -r "$f" ]; then
	named=$(tr -d '\r' <"$f" | awk '
		{
			eq = index($0, "=")
			if (!eq) next
			k = tolower(substr($0, 1, eq - 1))
			gsub(/[ \t]/, "", k)
			v[k] = toupper(substr($0, eq + 1))
		}
		END { print (v["ignored"] ~ /TERM|15/ && v["culprit"] ~ /M3-RUN/) ? 1 : 0 }')
	mask=$(norm "$(tr -d '\r' <"$f" | awk -F= 'tolower($1) ~ /^[ \t]*sigign[ \t]*$/ {v = $2} END {print v}')")
	p=$(pgrep -o -x m3-svc)
	live=$(norm "$(awk '/^SigIgn:/ {print $2}' "/proc/${p:-none}/status" 2>/dev/null)")
	boot=$(norm "$(cat /run/m3/boot-sigign 2>/dev/null)")
	if [ "$named" = 1 ] && [ -n "$mask" ] && { [ "$mask" = "$live" ] || [ "$mask" = "$boot" ]; }; then
		ok=1
	fi
else
	echo "no $f yet" >&2
fi
printf 'diag_ok=%s' "$ok"
