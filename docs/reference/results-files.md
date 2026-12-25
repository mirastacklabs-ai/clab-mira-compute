# Results files

Several labs ask you to save what you found under `/root/results` on the node. The formats are in each lab's task
sheet.

| Lab | File | Holds |
|---|---|---|
| [M1](../labs/m1-process-lifecycle.md) | `/root/results/m1-tree.txt` | The `m1-*` processes and the name of PID 1 |
| M1 | `/root/results/m1-reap.txt` | The leaf you signalled and who collected it |
| [M2](../labs/m2-zombies.md) | `/root/results/m2-parent.txt` | The zombies and their parent |
| [M3](../labs/m3-signals.md) | `/root/results/m3-diagnosis.txt` | The signal diagnosis |
| [M4](../labs/m4-load-vs-cpu.md) | `/root/results/m4-cause.txt` | The tasks behind the load |
| [M5](../labs/m5-noisy-neighbour.md) | `/root/results/m5-diagnosis.txt` | The other job, its cgroup and the shared CPU |
| [M6](../labs/m6-syscall-tracing.md) | `/root/results/m6-report-diag.txt` | Why there is no report |
| M6 | `/root/results/m6-report.txt` | The report itself, written by the program once fixed |
| M6 | `/root/results/m6-worker.txt` | Why the worker is stuck |
| [M7](../labs/m7-perf-flamegraphs.md) | `/root/results/m7.perf.data` | Your first recording; the checks read it |
| M7 | `/root/results/m7-flame.svg` | The flame graph |
| M7 | `/root/results/m7-hot.txt` | The function with the most self time |
| [M8](../labs/m8-troubleshooting.md) | `/root/results/m8-incident.txt` | The incident report |

The files live in the lab container, so `mira lab stop` and `mira lab reset` remove them. Copy out what you want to
keep:

```sh
docker --context colima-mira-lab cp clab-mira-compute-m7-perf-flamegraphs-node:/root/results/m7-flame.svg .
```

On Linux, drop `--context colima-mira-lab`.
