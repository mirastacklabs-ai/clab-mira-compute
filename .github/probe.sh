#!/bin/bash
# TEMPORARY probe driver for the m8 SLO. Never merged.
# usage: probe.sh verify <job> <weight|move> | probe.sh states <job> <label=action,...>...
# states are cumulative inside a job; each is measured after 330 s
set +e
set -uo pipefail
mode=$1 job=$2
shift 2
export MIRA_LAB_HOME="$HOME/mira-probe-home"
LAB=m8-troubleshooting
m=.dev/mira

# min/p50/max of the numeric excess values with epoch >= $2 in "<epoch> <excess|NA>" file $1
wx() {
	awk -v t="$2" '$1 >= t && $2 != "NA" {print $2}' "$1" | sort -g |
		awk '{v[NR] = $1} END { if (!NR) {print "wx_min=NA wx_p50=NA wx_max=NA n=0"; exit}
		     printf "wx_min=%s wx_p50=%s wx_max=%s n=%d\n", v[1], v[int((NR + 1) / 2)], v[NR], NR }'
}

$m course add ./ || exit 1

if [ "$mode" = verify ]; then
	if [ "$1" = move ]; then
		sed -i 's#echo 1 > /sys/fs/cgroup/batch/cpu.weight \&\& sleep 12#for p in $(pgrep -x m5-batch); do taskset -a -p -c 0 $p >/dev/null; done \&\& sleep 12#' "labs/$LAB/lab.yaml"
		grep -q 'taskset -a -p -c 0' "labs/$LAB/lab.yaml" || { echo "sed did not apply"; exit 1; }
		$m course add ./ || exit 1
	fi
	: >wx.all
	: >fix.at
	: >slo.last
	(while sleep 2; do
		C=$(docker ps --filter name=mira-verify --format '{{.Names}}' | grep -- '-node$' | head -n1)
		[ -n "$C" ] || continue
		docker exec "$C" cat /run/m8/slo.wx >>wx.all
		s=$(docker exec "$C" cat /run/m8/slo) && echo "$s" >slo.last
		if [ ! -s fix.at ]; then
			docker exec "$C" sh -c '[ "$(cat /sys/fs/cgroup/batch/cpu.weight)" = 1 ] || taskset -pc $(pgrep -o -x m5-batch) | grep -q ": 0$"' && date +%s >fix.at
		fi
	done) 2>sampler.err &
	sampler=$!
	$m lab verify "$LAB" --course compute --verbose >verify.log 2>&1
	rc=$?
	kill "$sampler"
	cat verify.log
	v=pass
	[ $rc = 0 ] || v=fail
	t4=$(sed -n 's/^ *\[ *\([0-9.]*\)s\] solution step.*/\1/p' verify.log | tail -n1)
	good=$(sed -n 's/.*good_pct=\([0-9.]*\).*/\1/p' slo.last)
	sort -u -k1,1n wx.all >wx.log
	# post-fix samples only: skip the interval the fix landed in
	from=$(($(cat fix.at 2>/dev/null || echo 9999999999) + 2))
	grep -h 'wx: min=' verify.log | sed 's/^/LABLINE /'
	echo "RESULT $job verify=$v t4_s=${t4:-NA} good_pct=${good:-NA} $(wx wx.log "$from")" | tee result.txt
	[ -s wx.log ] || { echo "no wx samples"; tail -n20 sampler.err; }
	exit $rc
fi

$m course use compute
$m lab start "$LAB" || exit 1
C=$(docker ps --format '{{.Names}}' | grep -- "$LAB-node\$" | head -n1)
[ -n "$C" ] || { docker ps -a; exit 1; }
sol() { /usr/bin/python3 -c 'import sys, yaml; print([s["cmd"] for s in yaml.safe_load(open(sys.argv[1]))["solution"] if s["task"] == sys.argv[2]][0])' "labs/$LAB/lab.yaml" "$1"; }

# wait 330 s, then report; $1 = job name
measure() {
	from=$(docker exec "$C" date +%s)
	sleep 330
	docker exec "$C" cat /run/m8/slo.wx >wx.log
	slo=$(docker exec "$C" cat /run/m8/slo)
	chk=$(docker exec "$C" sh /opt/lab/check-slo.sh)
	pct=${chk#*slo_good_pct=}
	v=$(awk -v p="$pct" 'BEGIN { if (p !~ /^[0-9.]+$/) print "error"; else print (p >= 90 ? "pass" : "fail") }')
	docker exec "$C" sh -c 'cut -d" " -f2- /run/m8/slo.why | tail -n 300 | sort | uniq -c | sort -rn | head -n5'
	p99=$(docker exec "$C" sh /opt/lab/check-p99-hold.sh)
	t3=$(awk -v p="${p99#*p99_stretch=}" 'BEGIN { print (p ~ /^[0-9.]+$/ && p <= 1.5) ? "pass" : "fail" }')
	echo "$slo | $chk | $p99"
	echo "RESULT $1 verify=$v t4_s=- good_pct=$pct t3_p99=$t3 $(wx wx.log $((from + 2)))" | tee -a result.txt
}

: >result.txt
weight() { docker exec "$C" sh -c "echo $1 > /sys/fs/cgroup/batch/cpu.weight" || exit 1; }
for state in "$@"; do
	IFS=, read -ra acts <<<"${state#*=}"
	for f in "${acts[@]}"; do
		case $f in
		t1 | t2 | t3) docker exec "$C" sh -c "$(sol "$f")" || echo "NOTE $job: solution $f exited $?" ;;
		w[0-9]*) weight "${f#w}" ;;
		chrt) docker exec "$C" sh -c 'p=$(pgrep -o -x m5-api) && chrt -f -p 1 "$p" && chrt -p "$p"' || exit 1 ;;
		*) echo "unknown action $f"; exit 1 ;;
		esac
	done
	measure "$job/${state%%=*}"
done
$m lab stop --force
