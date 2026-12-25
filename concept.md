# clab-mira-compute — Engineering Plan

## 1. Purpose

Containerlab labs for Linux compute: process lifecycle, signals, scheduling,
syscalls and CPU performance, taught by fixing faults.

## 2. Outcomes

- Explain fork/exec/wait/exit using /proc
- Diagnose zombies, hung processes and signal-handling bugs
- Tell load average apart from CPU %, and identify D-state tasks
- Use strace, perf and flame graphs to find a root cause

## 3. Real vs Modelled

| Real | Modelled / Limited |
|---|---|
| Processes, signals, syscalls, /proc, CFS, cgroup v2 cpu | NUMA, multi-socket |
| strace, perf (perf_event_paranoid set in VM profile) | Absolute CPU numbers (VM-dependent) |

Containers share the lab VM kernel. Kernel-wide changes happen in the VM only.

## 4. Depends On

- mira-lab-core >= C2 (F1–F5)
- Lab nodes: Containerlab `kind: linux`, privileged where perf/strace need it

## 5. course.yaml

```yaml
id: compute
title: Linux Compute
requires: []
vm: {profile: default}
teacher: teacher/instructions.md
show_allowlist: ["ps", "pstree", "top -b -n1", "cat /proc/*", "uptime", "pidstat", "mpstat"]
telemetry: {exporters: [host], dashboards: dashboards/}
```

## 6. Lab Catalog

| Folder | Module | Title | Level | Fault (topology `exec:`) | Key checks |
|---|---|---|---|---|---|
| m1-process-lifecycle | M1 | Process lifecycle | L1 | none (observe) | PID/PPID tree saved to /root/results matches workload |
| m2-zombies | M2 | Zombies & orphans | L2 | C app forks and never calls wait() | Zombie count = 0 |
| m3-signals | M3 | Signals | L2 | Service ignores SIGTERM | Stops gracefully < 5 s |
| m4-load-vs-cpu | M4 | Load vs CPU % | L2 | Tasks in D-state on throttled I/O | Cause saved: uninterruptible sleep |
| m5-noisy-neighbour | M5 | Scheduler & cgroups | L3 | CPU hog beside latency app | App p99 below threshold |
| m6-syscall-tracing | M6 | Syscall tracing | L2 | App blocks on futex / slow connect / missing file | Blocking syscall + cause saved |
| m7-perf-flamegraphs | M7 | perf & flame graphs | L3 | Binary with a hidden hot loop | Hot function named; fix verified |
| m8-troubleshooting | M8 | Incident: server slow | L4 | m2 + m3 + m5 faults combined | SLO met for 5 min |

After core F6 ships: randomise PIDs, process names, hog intensity and the M8 fault mix.

## 7. Telemetry

Host exporter: CPU per cgroup, run queue, context switches, load average, PSI cpu.
Dashboards: `cpu-overview.json`, `per-process.json`.

## 8. Milestones

| Milestone | Scope | Exit criteria |
|---|---|---|
| K0 | Repo, course.yaml, CI, m1 | `mira course add compute` + m1 smoke green (arm64 + amd64) |
| K1 | m2, m3, m4, m6 | Pilot cohort, >80% completion |
| K2 | m5, m7 | perf works in VM on both arches |
| K3 | m8 | Solution replay passes in CI |
| K4 | Instructor kit | Slides, rubric, answer keys |

## 9. Risks

| Risk | Mitigation |
|---|---|
| perf blocked in containers | VM profile sets perf_event_paranoid; privileged node |
| Multi-arch workload binaries | Build images multi-arch in CI (as clab-mira-rdma D16) |
| Tutor needs strace to coach | Keep strace out of the allowlist (it attaches to processes); the learner runs it |
