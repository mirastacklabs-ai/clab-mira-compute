#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# M7 deploy-time setup: build the indexer, keep a pristine copy and start it.
set -eu

src=/root/m7-perf-flamegraphs-src
mkdir -p /root/results /usr/local/lib/mira
[ -d "$src" ] || cp -r /opt/lab/src "$src"
make -C "$src" install
# The unchanged program, to compare against. Same CFLAGS as the Makefile.
gcc -O1 -g -fno-omit-frame-pointer -Wall -Wextra -pthread \
	-o /usr/local/lib/mira/m7-index.orig /opt/lab/src/m7-index.c

install -m 755 /opt/lab/m7-ctl /usr/local/bin/m7-ctl
m7-ctl start

mkdir -p /run/mira && touch /run/mira/ready
