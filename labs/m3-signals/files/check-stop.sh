#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-stop: start a throwaway m3-svc through /usr/local/bin/m3-run, send SIGTERM and
# print stop_ms=<time to a clean exit>, or stop_ms=99999. The learner's own
# service (state in /run/m3) is never touched.
probe=/run/m3-probe

# kill every m3-svc that runs with the probe state directory
reap_probe() {
	for p in $(pgrep -x m3-svc); do
		if grep -qzx "M3_STATE=$probe" "/proc/$p/environ" 2>/dev/null; then
			kill -KILL "$p" 2>/dev/null
		fi
	done
}

alive() {
	[ -d "/proc/$1" ] && ! grep -q '^State:[[:space:]]*Z' "/proc/$1/status" 2>/dev/null
}

now_ms() {
	echo $(($(date +%s%N) / 1000000))
}

reap_probe
rm -rf "$probe"
mkdir -p "$probe"
M3_STATE=$probe setsid -f sh /usr/local/bin/m3-run </dev/null >"$probe/log" 2>&1

deadline=$(($(now_ms) + 3000))
while [ ! -s "$probe/pid" ] && [ "$(now_ms)" -lt "$deadline" ]; do
	sleep 0.05
done
pid=$(cat "$probe/pid" 2>/dev/null)

ms=99999
if [ -n "$pid" ]; then
	start=$(now_ms)
	kill -TERM "$pid" 2>/dev/null
	while alive "$pid" && [ $(($(now_ms) - start)) -lt 6000 ]; do
		sleep 0.05
	done
	elapsed=$(($(now_ms) - start))
	if ! alive "$pid" && grep -qx 'clean_exit=1' "$probe/clean" 2>/dev/null; then
		ms=$elapsed
	else
		echo "the probe did not stop cleanly on SIGTERM" >&2
	fi
else
	echo "the probe did not start: check /usr/local/bin/m3-run" >&2
fi
reap_probe
printf 'stop_ms=%s' "$ms"
