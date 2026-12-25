#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
set -eu

mkdir -p /root/results /root/m5-noisy-neighbour-src
cp /opt/lab/src/* /root/m5-noisy-neighbour-src/
make -C /root/m5-noisy-neighbour-src install

CPU=1
[ "$(nproc)" -ge 4 ] || CPU=$(($(nproc) - 1))
CPU=$CPU BATCH_WEIGHT=10000 sh /opt/lab/cg-init.sh

mkdir -p /run/mira && touch /run/mira/ready
