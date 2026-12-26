#!/bin/sh
# Runs in the m5 node: 3 cycles of 10 broken and 60 fixed consecutive check-p99 readings.
w=/sys/fs/cgroup/batch/cpu.weight
cpu=$(cat /run/m5/cpu)
read_n() {
	i=1
	while [ "$i" -le "$3" ]; do
		v=$(sh /opt/lab/check-p99.sh)
		echo "R state=$1 cycle=$2 i=$i v=${v#p99_stretch=} stats=[$(cat /run/m5/stats)] steal=$(awk -v c="cpu$cpu" '$1 == c {print $9}' /proc/stat)"
		i=$((i + 1))
	done
}
echo "E kernel=$(uname -r) nproc=$(nproc) cpu=$cpu"
for c in 1 2 3; do
	echo 10000 >$w
	sleep 12
	read_n broken "$c" 10
	echo 1 >$w
	sleep 12
	read_n fixed "$c" 60
done
