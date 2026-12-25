#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# M8 deploy-time setup: build the services and start them.
set -eu

mkdir -p /root/results /run/m2 /run/m3 /run/m8 /root/m8-troubleshooting-src
cp /opt/lab/src/* /root/m8-troubleshooting-src/
make -C /root/m8-troubleshooting-src install
install -m 755 /opt/lab/m2-ctl /opt/lab/m3-run /opt/lab/m3-ctl /usr/local/bin/

CPU=2
[ "$(nproc)" -ge 4 ] || CPU=$(($(nproc) - 1))
CPU=$CPU BATCH_WEIGHT=10000 sh /opt/lab/cg-init.sh

m2-ctl start
m3-ctl start
# the monitor stays off the api's CPU, so it does not disturb what it measures
others=$(seq 0 $(($(nproc) - 1)) | grep -vx "$CPU" | paste -sd, -)
pgrep -f '^sh /opt/lab/m8-slo.sh' >/dev/null ||
	setsid -f taskset -c "${others:-0}" sh /opt/lab/m8-slo.sh </dev/null >>/var/log/m8-slo.log 2>&1

mkdir -p /run/mira && touch /run/mira/ready
