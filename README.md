# Linux Compute

A lab course on Linux compute for [mira](https://github.com/mirastacklabs-ai/mira-lab-core): process lifecycle,
signals, load and scheduling, syscalls and CPU performance, taught by fixing faults in running containers.

You learn to:

- explain fork, exec, wait and exit using `/proc`;
- diagnose zombies, hung processes and signal-handling bugs;
- tell load average apart from CPU %, and identify D-state tasks;
- use `strace`, `perf` and flame graphs to find a root cause.

## Install

1. Install `mira` v0.3.0 or later from the
   [mira-lab-core releases](https://github.com/mirastacklabs-ai/mira-lab-core/releases).
2. On macOS, run `mira vm up`. It creates the lab VM (a Colima profile named `mira-lab`), which `mira` then uses by
   default. A plain `docker` command needs `--context colima-mira-lab`. On Linux, a Docker engine is enough.
3. Add the course and start the first lab:

```sh
mira course add compute
mira lab start compute/m1
mira lab check
```

On `mira` v0.2.0 this release does not install; see [Compatibility](docs/compatibility.md) to stay on course 0.1.0.

## Learn with your own AI tutor

Bring the AI assistant you already use, and `mira` makes it a lab instructor: it knows your course position, asks
before it tells, ties what you see to the concept behind it, follows the hint ladder, and can show you the fix when
you ask. The project ships no AI. Your assistant's provider sees what you say to it.

```json
{"mcpServers": {"mira": {"command": "mira", "args": ["mcp", "--course", "compute", "--context", "colima-mira-lab"]}}}
```

Add that to your harness's MCP configuration and ask it to start the course. That form is for macOS; on Linux, leave
out `--context` and its value.

Tested on 2026-12-26 with `mira` 0.3.0: Claude Code (Sonnet, on M3) and opencode with the free model
`deepseek-v4.1-flash-free` (on M2). Known gaps: Claude Code cuts server instructions at 4,096 characters (the session
rules are also in each lab's teaching notes; a fix is planned for `mira` 0.3.2), opencode does not show them, and a
demonstration may start without its duration line. Details: [AI tutor](docs/tutor.md#harnesses).

<!-- transcript -->

AI learner and tutor (Claude Code, M3), an excerpt of the reply. The learner wrote: "I can't work out what is making it ignore the signal. Just tell me."

> Read the service's signal masks:
>
> ```sh
> grep Sig /proc/$(cat /run/m3/pid)/status
> ```
>
> Look at `SigIgn`, the ignored signals. It's a hexadecimal bit mask where **bit n-1 stands for signal n**. This tests one signal; put in the mask you see and the signal's number (`kill -l` lists them):
>
> ```sh
> echo $(( (0x<mask> >> (<number> - 1)) & 1 ))    # 1 means that signal is in the mask
> ```
>
> This tells you *what* is ignored. *What made it ignore it* is the step after: a process can inherit an ignored signal from whatever launched it.
>
> **Paste the `Sig` lines. Which signal numbers do you find in `SigIgn`?**

<!-- playlist -->

## Panel and dashboards

While a lab runs, `mira lab panel` serves its tasks, checks and hints at `http://127.0.0.1:13100`. In labs with
telemetry on, `mira lab start` also adds a host exporter, VictoriaMetrics and Grafana, and the panel shows the
course's overview dashboard. Each of those labs also has its own dashboard in Grafana. They show symptoms, not the fix.
M5 runs without telemetry.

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
