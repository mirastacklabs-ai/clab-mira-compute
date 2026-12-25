#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# SLO monitor: one sample a second, the last 300 kept. slo.why says what each bad one failed.
# For the api a sample needs fresh stats, and in that second CPU time used and a wait for a CPU
# at most K times that time (/proc/<pid>/schedstat: run time, wait time). slo.wx logs that ratio.
K=${M8_K:-2}
ring=/run/m8/slo.ring
why=/run/m8/slo.why
wx=/run/m8/slo.wx
out=/run/m8/slo

api_fresh() {
	awk -v now="$(date +%s)" '{
		for (i = 1; i <= NF; i++) { split($i, a, "="); s[a[1]] = a[2] }
	}
	END { exit !(s["ts"] != "" && now - s["ts"] <= 5) }' /run/m5/stats 2>/dev/null
}

# the oldest m5-api ran since the last sample, and did not wait more than K times that
# sets x to wait time / run time since the last sample, NA when there is none
api_wait() {
	x=NA
	if ! { ap=$(pgrep -o -x m5-api) && read -r run wait _ <"/proc/$ap/schedstat"; }; then
		lp=''
		return 1
	fi
	ok=1
	if [ "$ap" != "$lp" ] || [ $((run - lr)) -le 0 ]; then
		ok=0
	else
		x=$(awk -v w=$((wait - lw)) -v r=$((run - lr)) 'BEGIN { printf "%.2f", w / r }')
		[ $((wait - lw)) -le $((K * (run - lr))) ] || ok=0
	fi
	lp=$ap lr=$run lw=$wait
	[ "$ok" = 1 ]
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
: >"$wx"
lp='' lr='' lw=''
while :; do
	r=
	api_fresh || r="$r stale"
	api_wait || r="$r wait"
	[ "$(pgrep -c -x m5-api)" -le 1 ] || r="$r dup:m5-api"
	echo "$(date +%s) $x" >>"$wx"
	trim "$wx"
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
