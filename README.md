# Linux Compute

A lab course on Linux compute for [mira](https://github.com/mirastacklabs-ai/mira-lab-core): process lifecycle,
signals, load and scheduling, syscalls and CPU performance, taught by fixing faults in running containers.

You learn to:

- explain fork, exec, wait and exit using `/proc`;
- diagnose zombies, hung processes and signal-handling bugs;
- tell load average apart from CPU %, and identify D-state tasks;
- use `strace`, `perf` and flame graphs to find a root cause.

## Install

1. Install `mira` v0.2.0 or later from the
   [mira-lab-core releases](https://github.com/mirastacklabs-ai/mira-lab-core/releases).
2. On macOS, start the lab VM (a Colima profile named `mira`) as described in the mira-lab-core README, and select
   it with `export MIRA_DOCKER_CONTEXT=colima-mira`. On Linux, a Docker engine is enough.
3. Add the course and start the first lab:

```sh
mira course add compute
mira lab start compute/m1
mira lab check
```

## Labs

| Lab id | Alias | Level | The fault |
|---|---|---|---|
| `m1-process-lifecycle` | `m1` | L1 | None: observe a live process tree |
| `m2-zombies` | `m2` | L2 | A program forks and never calls `wait` |
| `m3-signals` | `m3` | L2 | A service ignores `SIGTERM` |
| `m4-load-vs-cpu` | `m4` | L2 | High load average with idle CPUs |
| `m5-noisy-neighbour` | `m5` | L3 | A CPU hog runs beside a latency-sensitive app |
| `m6-syscall-tracing` | `m6` | L2 | An app is stuck and says nothing |
| `m7-perf-flamegraphs` | `m7` | L3 | A program has a hidden hot loop |
| `m8-troubleshooting` | `m8` | L4 | "The server is slow": several faults at once |

## What's real vs modelled

| Real | Modelled or limited |
|---|---|
| Processes, signals, syscalls, `/proc`, the CPU scheduler, cgroup v2 `cpu` | NUMA, multi-socket |
| `strace` and `perf` (software events) | Absolute CPU numbers, which depend on the VM; no hardware PMU |

Every lab node is a container. Containers share the lab VM's kernel, and the PIDs you see are the container's own
PID namespace view.

## License

Apache-2.0, see [LICENSE](LICENSE). Development notes are in `CONTRIBUTING.md` in the repository.
