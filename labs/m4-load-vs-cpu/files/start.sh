#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# M4 deploy-time setup: build the app and start the flusher.
set -eu

mkdir -p /root/results /root/m4-load-vs-cpu-src
cp /opt/lab/src/* /root/m4-load-vs-cpu-src/
make -C /root/m4-load-vs-cpu-src install

pgrep -x m4-flusher >/dev/null || setsid -f m4-flusher </dev/null >>/var/log/m4-flusher.log 2>&1

mkdir -p /run/mira && touch /run/mira/ready
