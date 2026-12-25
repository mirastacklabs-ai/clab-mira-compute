#!/bin/bash
# SPDX-License-Identifier: Apache-2.0
# Probe only: broken and fixed timing values with telemetry on. Env: LAB, ARCH, REPLICA.
set +e
case "$LAB" in
m5) node=clab-mira-compute-m5-noisy-neighbour-node ;;
m8) node=clab-mira-compute-m8-troubleshooting-node ;;
esac
kv() { echo "RESULT arch=$ARCH lab=$LAB replica=$REPLICA $*"; }
in_node() { docker exec "$node" sh -c "$1"; }
die() {
	echo "PROBE-FAIL: $*"
	docker ps -a
	in_node 'cat /run/m5/stats /run/m8/slo; tail -n 20 /run/m8/slo.why; ps -eo pid,psr,stat,pcpu,comm'
	exit 1
}
# five reads of the check's p99 script, 3 s apart; prints min and max
p99() {
	for _ in 1 2 3 4 5; do
		in_node 'sh /opt/lab/check-p99.sh' | sed 's/^p99_stretch=//'
		echo
		sleep 3
	done | grep -v '^NA$' | sort -g | awk 'NF {a[++n] = $1} END {if (n) print a[1], a[n]; else print "NA NA"}'
}
# wait/run ratios logged by the m8 monitor since epoch $1
wx() {
	in_node "awk -v t=$1 '\$1 >= t && \$2 != \"NA\" {print \$2}' /run/m8/slo.wx" | sort -g |
		awk '{a[NR] = $1} END {if (NR) printf "wx_min=%s wx_p50=%s wx_p99=%s wx_max=%s wx_n=%d", a[1], a[int((NR+1)/2)], a[int((NR*99+99)/100)], a[NR], NR; else printf "wx_min=NA"}'
}
good() { in_node "sed -n 's/.*good_pct=\\([0-9.]*\\).*/\\1/p' /run/m8/slo"; }
check() {
	.dev/mira lab check >check.log 2>&1
	rc=$?
	cat check.log
	if [ "$rc" -eq 0 ]; then kv "state=$1 check=PASS"; else kv "state=$1 check=FAIL rc=$rc"; fi
	[ "$1" = broken ] && [ "$rc" -eq 0 ] && bad=1
	[ "$1" = fixed ] && [ "$rc" -ne 0 ] && bad=1
}
bad=0
echo "nproc=$(nproc)"
.dev/mira course add ./ || die "course add"
.dev/mira lab start "compute/$LAB" || die "lab start"
docker ps --format '{{.Names}} {{.Image}}'
[ "$(docker ps -q | wc -l)" -ge 2 ] || die "no telemetry containers running"
docker stats --no-stream

# broken: m8 needs a full 300 s window before its SLO check gives a number
if [ "$LAB" = m8 ]; then sleep 320; else sleep 30; fi
read -r lo hi <<<"$(p99)"
kv "state=broken p99_min=$lo p99_max=$hi"
if [ "$LAB" = m8 ]; then
	kv "state=broken p99_hold=$(in_node 'sh /opt/lab/check-p99-hold.sh' | cut -d= -f2)"
	kv "state=broken good_pct=$(good) $(wx 0)"
fi
check broken

.dev/mira lab solution --apply --yes || die "solution --apply"
# m8: wait until every sample in the 300 s window is from after the fix
if [ "$LAB" = m8 ]; then
	kv "state=at_solution_exit good_pct=$(good)"
	since=$(in_node 'date +%s')
	sleep 310
else
	sleep 30
fi
read -r lo hi <<<"$(p99)"
kv "state=fixed p99_min=$lo p99_max=$hi"
if [ "$LAB" = m8 ]; then
	kv "state=fixed p99_hold=$(in_node 'sh /opt/lab/check-p99-hold.sh' | cut -d= -f2)"
	kv "state=fixed good_pct=$(good) $(wx "$since")"
	in_node "awk -v t=$since '\$1 >= t' /run/m8/slo.why | cut -d' ' -f2- | sort | uniq -c"
fi
check fixed
docker stats --no-stream
.dev/mira lab stop --force
[ "$bad" -eq 0 ] || echo "CHECK-EXPECTATION-MISSED"
exit 0
