# Node image

`ghcr.io/mirastacklabs-ai/mira-compute-node:<course version>` is the one image every lab runs, for linux/amd64 and
linux/arm64. It is based on Debian trixie and holds tools only: the lab programs are compiled from their sources when
the lab starts.

| Package | Gives |
|---|---|
| procps, psmisc, sysstat | `ps`, `top`, `pgrep`, `pstree`, `killall`, `pidstat`, `mpstat` |
| strace, linux-perf, gdb | `strace`, `perf`, `gdb` |
| stress-ng | load generators |
| gcc, libc6-dev, make, perl | building the lab programs, running FlameGraph |
| util-linux, iproute2 | `taskset`, `chrt`, `setsid`, `unshare`, `ip`, `ss` |
| container init | a minimal PID 1 |
| less, vim-tiny (`vi`), file, ca-certificates | editing and looking around |

[FlameGraph](https://github.com/brendangregg/FlameGraph) is in `/opt/FlameGraph` (on `PATH`), pinned to a commit. It
is licensed under CDDL-1.0 and ships unmodified, with its license notices in the scripts.
