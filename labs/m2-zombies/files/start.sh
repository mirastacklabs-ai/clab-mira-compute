#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# M2 deploy-time setup: build the service and start it.
set -eu

mkdir -p /root/results /run/m2 /root/m2-zombies-src
cp /opt/lab/src/* /root/m2-zombies-src/
make -C /root/m2-zombies-src install
install -m 755 /opt/lab/m2-ctl /usr/local/bin/m2-ctl

m2-ctl start

mkdir -p /run/mira && touch /run/mira/ready
