# Telemetry and dashboards

`mira lab start` adds three containers to the running lab: `mira-host-exporter` (reads the lab VM's `/proc` and
`/sys`), VictoriaMetrics (scrapes it every 2 s and keeps 1 day) and Grafana (anonymous viewer, no login). They are
not part of the lab, and `mira lab verify` never adds them. `mira lab start --no-telemetry` starts a lab without
them. The first start with telemetry pulls three images.

## Where to open it

`mira lab start` prints the Grafana URL, and `mira lab status --json` reports it as `grafana_url`. The port depends
on the Docker context:

| Context | Port |
|---|---|
| `colima-mira-lab` | 13010 |
| `colima-mira-lab-amd64` | 13011 |
| `colima-mira` | 13000 |
| `colima-mira-amd64` | 13001 |
| any other, such as `default` on Linux | 13002 |

`MIRA_GRAFANA_PORT` overrides it.

## Boards

| Board | UID | Shows |
|---|---|---|
| Compute: overview | `compute-overview` | run queue, load, CPU by mode and by CPU, context switches, forks, pressure, container CPU |
| M1: process lifecycle | `compute-m1` | forks, run queue, container CPU, context switches |
| M2: zombies | `compute-m2` | forks, container CPU and memory, run queue |
| M3: signals | `compute-m3` | container CPU and memory, forks, run queue |
| M4: high load, idle CPU | `compute-m4` | load, idle CPU, run queue, blocked tasks, pressure, container CPU |
| M5: a slow service next to a busy job | `compute-m5` | container CPU, pressure and throttling, per-CPU busy, run queue |
| M6: a quiet process | `compute-m6` | container CPU and memory, context switches, forks |
| M7: CPU hot spot | `compute-m7` | container CPU and pressure, per-CPU busy, run queue |
| M8: troubleshooting | `compute-m8` | container CPU, pressure, throttling and memory, forks, load, per-CPU busy, run queue |

Every panel has a description (the `i` next to its title) that says what the signal means and whether it covers the
whole VM or one container. All containers share one kernel, so host panels include everything running on the VM.

Container lines are labelled with the 12-digit id that `docker ps` shows. Pick your lab node in the `container` box:

```sh
docker --context colima-mira-lab ps --filter name=clab-mira-compute   # drop --context on Linux
```

## Direct links

A board opens without clicks, in the light theme and without Grafana's menus, at:

```text
http://127.0.0.1:13010/d/compute-m4?kiosk&theme=light&refresh=5s&from=now-10m&to=now
```

Change the port to the one `mira lab start` printed, and the UID to the board you want.

## What the boards cannot show

The host exporter reads the VM and each container as a whole. It does not export:

- anything per process or per thread: states such as zombie or `D`, wait channels, signal masks or system calls;
- the run delay of a process or cgroup (`schedstat`);
- cgroups nested inside a container, or their weights and quotas;
- the labs' own measurements, such as M5's p99 stretch or M8's service objective.

Read those on the node, in the panel's check results or with the [AI tutor](../tutor.md).

`procs_blocked` counts tasks waiting for block I/O. Other uninterruptible waits are not counted, so it can stay at 0
while the load average is high.

See the [metrics reference](../reference/metrics.md) for every series.

## Security

Grafana listens on loopback (`127.0.0.1`) only and lets an anonymous viewer in, with no login. That assumes a
single-user machine: any other user or program on it can read the boards. Do not forward or publish the port.
