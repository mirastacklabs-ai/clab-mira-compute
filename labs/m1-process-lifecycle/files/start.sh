#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# M1 deploy-time setup: build the apps and start the process tree.
set -eu

mkdir -p /root/results /run/m1 /root/m1-process-lifecycle-src
cp /opt/lab/src/* /root/m1-process-lifecycle-src/
make -C /root/m1-process-lifecycle-src install

pgrep -x m1-root >/dev/null || setsid -f m1-tree </dev/null >>/var/log/m1-tree.log 2>&1

mkdir -p /run/mira && touch /run/mira/ready
