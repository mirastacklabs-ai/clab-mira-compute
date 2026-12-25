#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# SLO monitor: one sample a second, the last 300 kept. slo.why says what each bad one failed.
ring=/run/m8/slo.ring
why=/run/m8/slo.why
out=/run/m8/slo

api_ok() {
	awk -v now="$(date +%s)" '{
		for (i = 1; i <= NF; i++) { split($i, a, "="); s[a[1]] = a[2] }
	}
	END { exit !(s["p99_stretch"] != "" && now - s["ts"] <= 5 && s["p99_stretch"] + 0 <= 1.5) }' /run/m5/stats 2>/dev/null
}

# etimes is the process's age, not the time since it died: a dead one counts once it is 2 s old,
# so one collected on the parent's next pass does not
table_ok() {
	ps -eo stat=,etimes= | awk '$1 ~ /^Z/ && $2 >= 2 {c++} END {exit c > 0}'
}

# adds to $r when no process named $1 runs, or all of them are stopped
running() {
	if ! pgrep -x "$1" >/dev/null; then
		r="$r down:$1"
	elif ! pgrep -x -r D,R,S "$1" >/dev/null; then
		r="$r stopped:$1"
	fi
}

stop_reason() {
	p=$(pgrep -o -x m3-svc) || {
		r="$r down:m3-svc"
		return
	}
	m=$(awk '/^SigIgn:/ {print $2}' "/proc/$p/status" 2>/dev/null)
	[ -n "$m" ] && [ $(((0x$m >> 14) & 1)) -eq 0 ] || r="$r term"
}

# keep the last 300 lines of $1
trim() {
	tail -n 300 "$1" >"$1.tmp" && mv "$1.tmp" "$1"
}

mkdir -p /run/m8
# one monitor only: a second one would empty the ring and add samples of its own
exec 9>/run/m8/slo.lock
flock -n 9 || {
	echo "m8-slo: already running" >&2
	exit 1
}
: >"$ring"
: >"$why"
while :; do
	r=
	api_ok || r="$r p99"
	table_ok || r="$r zombie"
	stop_reason
	running m2-spawner
	running m5-batch
	pgrep -x m5-api >/dev/null || r="$r down:m5-api"
	if [ -z "$r" ]; then
		echo 1 >>"$ring"
	else
		echo 0 >>"$ring"
		echo "$(date +%s)$r" >>"$why"
		trim "$why"
	fi
	trim "$ring"
	awk -v pid=$$ '{ n++; g += $1 } END { if (n) printf "window_s=%d good_pct=%.1f pid=%d\n", n, 100 * g / n, pid }' \
		"$ring" >"$out.tmp" && mv "$out.tmp" "$out"
	# sleep to the next full second, so 300 samples are 300 s
	sleep "$(date +%N | awk '{ s = 1 - $1 / 1e9; printf "%.3f", (s < 0.05 ? s + 1 : s) }')"
done
