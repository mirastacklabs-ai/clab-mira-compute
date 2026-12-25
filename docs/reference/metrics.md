# Metrics

The series that `mira-host-exporter` (part of mira-lab-core 0.3.0) serves and VictoriaMetrics stores. They are the
only lab metrics: the lab nodes themselves are not scraped. Query them in Grafana or with the AI tutor.

"Host" means the whole lab VM (or your Linux machine), including every container on it.

## Host

| Series | Labels | Type | Meaning |
|---|---|---|---|
| `mira_host_cpu_seconds_total` | `cpu`, `mode` | counter | CPU time; `mode` is `user`, `nice`, `system`, `idle`, `iowait`, `irq`, `softirq` or `steal` |
| `mira_host_context_switches_total` | | counter | context switches |
| `mira_host_forks_total` | | counter | processes and threads created |
| `mira_host_procs_running` | | gauge | tasks running or runnable |
| `mira_host_procs_blocked` | | gauge | tasks blocked waiting for block I/O |
| `mira_host_load1`, `mira_host_load5`, `mira_host_load15` | | gauge | load averages |
| `mira_host_memory_bytes` | `field` | gauge | `MemTotal`, `MemFree`, `MemAvailable`, `Buffers`, `Cached`, `SwapTotal`, `SwapFree`, `Dirty` |
| `mira_host_pressure_seconds_total` | `resource`, `kind` | counter | PSI stall time; `resource` is `cpu`, `memory` or `io`, `kind` is `some` or `full` |
| `mira_host_disk_read_bytes_total`, `mira_host_disk_written_bytes_total` | `device` | counter | bytes read and written |
| `mira_host_disk_io_seconds_total` | `device` | counter | time the device had I/O in progress |
| `mira_host_net_receive_bytes_total`, `..._packets_total`, `..._drops_total` | `dev` | counter | received, per interface (`veth` pairs are left out) |
| `mira_host_net_transmit_bytes_total`, `..._packets_total`, `..._drops_total` | `dev` | counter | sent, per interface |
| `mira_host_source_up` | `source` | gauge | 1 if the exporter could read that source in the last scrape |

## Containers

`container` is the first 12 hex digits of the Docker container id. A container's numbers include the cgroups nested
inside it.

| Series | Labels | Type | Meaning |
|---|---|---|---|
| `mira_cgroup_cpu_usage_seconds_total` | `container` | counter | CPU time used |
| `mira_cgroup_cpu_throttled_seconds_total` | `container` | counter | time throttled by the container's own CPU quota |
| `mira_cgroup_memory_bytes` | `container` | gauge | memory charged |
| `mira_cgroup_pressure_seconds_total` | `container`, `resource`, `kind` | counter | PSI stall time of the container |

## Examples

```promql
rate(mira_host_forks_total[20s])
100 * rate(mira_host_pressure_seconds_total{resource="cpu",kind="some"}[20s])
rate(mira_cgroup_cpu_usage_seconds_total[20s])
```

VictoriaMetrics also stores its own `up` and `scrape_*` series for the exporter.
