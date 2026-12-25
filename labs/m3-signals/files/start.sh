#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
set -eu

mkdir -p /root/results /run/m3 /root/m3-signals-src
cp /opt/lab/src/* /root/m3-signals-src/
make -C /root/m3-signals-src install
install -m 755 /opt/lab/m3-run /opt/lab/m3-ctl /usr/local/bin/

m3-ctl start
awk '/^SigIgn:/ {print $2}' "/proc/$(cat /run/m3/pid)/status" >/run/m3/boot-sigign

mkdir -p /run/mira && touch /run/mira/ready
