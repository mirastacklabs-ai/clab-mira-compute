# clab-mira-compute

A lab course on Linux compute for [mira](https://github.com/mirastacklabs-ai/mira-lab-core): process lifecycle,
signals, load and scheduling, syscalls and CPU performance, taught by fixing faults in running containers.

<!-- playlist -->

You learn to:

- explain `fork`, `exec`, `wait` and `exit` using `/proc`;
- diagnose zombies, hung processes and signal-handling problems;
- tell load average apart from CPU %, and identify tasks in uninterruptible sleep;
- share a CPU between jobs with cgroup v2;
- use `strace`, `perf` and flame graphs to find a root cause.

The course has eight [labs](labs/index.md), automatic checks with hints, a [local panel](gui/panel.md),
[dashboards](gui/grafana.md) and an [AI tutor](tutor.md) that runs in the assistant you already use.

Start with [Install](install/index.md) and [Getting started](getting-started.md). See also
[troubleshooting](troubleshooting.md), the [FAQ](faq.md) and [compatibility](compatibility.md).
