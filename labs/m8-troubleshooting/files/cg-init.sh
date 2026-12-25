#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
set -eu
export CPU="${CPU:-1}"
BATCH_WEIGHT="${BATCH_WEIGHT:-10000}"
cg=/sys/fs/cgroup

case "$(cut -d: -f3 /proc/1/cgroup)" in
/ | /init) ;;
*)
	echo "cg-init: not a private cgroup namespace" >&2
	exit 1
	;;
esac

mkdir -p $cg/init $cg/api $cg/batch /run/m5
echo "$CPU" >/run/m5/cpu

i=0
while :; do
	# shellcheck disable=SC2013
	for p in $(cat $cg/cgroup.procs); do
		echo "$p" 2>/dev/null >$cg/init/cgroup.procs || true
	done
	if echo +cpu 2>/dev/null >$cg/cgroup.subtree_control; then
		break
	fi
	i=$((i + 1))
	[ "$i" -lt 50 ] || { echo "cg-init: cannot enable the cpu controller" >&2; exit 1; }
done

echo 100 >$cg/api/cpu.weight
echo "$BATCH_WEIGHT" >$cg/batch/cpu.weight

start() {
	pgrep -x "$2" >/dev/null && return 0
	# shellcheck disable=SC2016
	setsid -f sh -c 'echo $$ >"/sys/fs/cgroup/$1/cgroup.procs" && exec taskset -c "$CPU" "$2"' \
		sh "$1" "$2" </dev/null >>"/var/log/$2.log" 2>&1
}

start api m5-api
start batch m5-batch
