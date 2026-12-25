#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# M6 deploy-time setup: build the apps and start the two stuck programs.
set -eu

mkdir -p /root/results /run/m6 /root/m6-syscall-tracing-src
cp /opt/lab/src/* /root/m6-syscall-tracing-src/
make -C /root/m6-syscall-tracing-src install

pgrep -x m6-report >/dev/null || setsid -f m6-report </dev/null >>/var/log/m6-report.log 2>&1
pgrep -x m6-worker >/dev/null || setsid -f m6-worker </dev/null >>/var/log/m6-worker.log 2>&1

mkdir -p /run/mira && touch /run/mira/ready
