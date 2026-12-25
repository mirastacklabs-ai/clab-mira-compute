# Labs

Each lab is a Containerlab topology with a task sheet, automatic checks, hints and a worked solution. Start one with
`mira lab start compute/m1` (see [Getting started](../getting-started.md)). Each lab states what is real and what is
modelled.

| Lab | Lab id | Level | What you do |
|---|---|---|---|
| [M1: Process lifecycle](m1-process-lifecycle.md) | `m1-process-lifecycle` | L1 | Observe a live process tree, and watch a child exit and be collected. |
| [M2: Zombies](m2-zombies.md) | `m2-zombies` | L2 | Find why dead processes pile up, and stop it while the service keeps running. |
| [M3: Signals](m3-signals.md) | `m3-signals` | L2 | Find why a service will not stop, and make it stop gracefully. |
| [M4: Load vs CPU](m4-load-vs-cpu.md) | `m4-load-vs-cpu` | L2 | Explain a high load average on idle CPUs, and clear it. |
| [M5: Noisy neighbour](m5-noisy-neighbour.md) | `m5-noisy-neighbour` | L3 | Protect a latency-sensitive service from another job without killing it. |
| [M6: Syscall tracing](m6-syscall-tracing.md) | `m6-syscall-tracing` | L2 | Find out what two silent programs are waiting for. |
| [M7: perf and flame graphs](m7-perf-flamegraphs.md) | `m7-perf-flamegraphs` | L3 | Profile a slow program, fix it and prove the speedup. |
| [M8: Troubleshooting](m8-troubleshooting.md) | `m8-troubleshooting` | L4 | Work a "the server is slow" ticket and hold a service level. |

A lab's short alias (`m1` to `m8`) works in place of its id in `mira` commands. The container of a lab is
`clab-mira-compute-<lab id>-node`.

## Course map and resume

`mira course` prints your progress, and `mira lab panel` shows it in a Course view. Pause with `mira lab stop`;
`mira course resume` restarts the lab and replays the tasks you finished. A task you left unfinished restarts from its
beginning. See [progress and resume](../tutor.md#progress-and-resume).
