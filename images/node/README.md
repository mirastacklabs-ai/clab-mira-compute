# Node image

`ghcr.io/mirastacklabs-ai/mira-compute-node:<course version>` is the one image every lab runs, for linux/amd64 and
linux/arm64. It holds tools only; lab apps are compiled from `labs/<id>/files/src/` when the lab starts.

| Package | Gives |
|---|---|
| procps, psmisc, sysstat | `ps`, `top`, `pgrep`, `pstree`, `killall`, `pidstat`, `mpstat` |
| strace, linux-perf, gdb | `strace`, `perf`, `gdb` |
| stress-ng | load generators |
| gcc, libc6-dev, make, perl | building the lab apps, running FlameGraph |
| util-linux, iproute2 | `taskset`, `setsid`, `unshare`, `ip`, `ss` |
| tini | PID 1: reaps orphans |
| less, vim-tiny (`vi`), file, ca-certificates | editing and looking around |

[FlameGraph](https://github.com/brendangregg/FlameGraph) is in `/opt/FlameGraph` (on `PATH`), pinned to a commit by
`FLAMEGRAPH_REF`. It is licensed under CDDL-1.0 and ships unmodified, with its license notices in the scripts.

## Changing the image

Only the course controller changes the Dockerfile: every lab shares it. Lab authors send the exact change to the
controller instead. After a change run `make image image-smoke`.
