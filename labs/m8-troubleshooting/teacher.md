# M8 teacher notes

## Learning goals

- Work a ticket from symptoms to causes without being told which tool to start with.
- Separate three independent faults on one server, and fix each without taking away a service or a job.
- Hold an SLO with an error budget, and say why it lags behind the fix.
- Write a short incident report that names mechanisms, not symptoms.

## Concepts by task

- t1: zombies, `wait`, `SIGCHLD` (M2).
- t2: signal dispositions, inheritance across `exec`, graceful stop (M3).
- t3: CPU pinning, cgroup v2 `cpu.weight` and `cpu.max` (M5).
- t4: USE triage, SLO, error budget, sliding window, incident report.

## Checks

Measured on arm64 (colima-mira, 8 CPUs, kernel 7.3), 5 `mira lab check` runs broken and 5 fixed.

### t1-zombies

Highest number of zombies at least 2 s old in 3 samples. Broken: 5 to 40, rising to the cap. Fixed: 0.

### t1-running

Increase of `jobs=` in 2 s. Broken: 3 or 4, then 0 once the cap of 40 is reached. Fixed: 4.

### t2-sigign

Bit 14 of `SigIgn` of the oldest `m3-svc`. Broken: 1. Fixed: 0.

### t2-stop

Time for a probe instance to stop. Broken: 99999 (no clean exit). Fixed: 1114 to 1153 ms.

### t3-p99

The service's p99 stretch over its last 1000 requests, the best read in 30 s (it stops at the first at or below 1.5),
so one host stall does not fail a good fix. `NA` if there is no read with 500 requests in the window.

Measured in CI (run 51828739009):

| Setting | p99 stretch | Passes t3 | Passes t4 |
|---|---|---|---|
| neighbour unfixed (nothing, t1, t2 or both fixed) | about 149 | no | no |
| weight 1 or batch moved to CPU 0 (amd64 x8, arm64 x3) | 1.5 or less | yes | yes |
| weight 5 | 1.50 (on the limit) | borderline | yes |
| weight 10 (2 runs) | 1.69, 2.32 | no | yes |
| weight 30 | 1.00 | yes | yes |
| weight 100 (equal), amd64 | 2.50 | no | yes |
| `chrt -f 1` on the api | 1.00 | yes | yes |

### t3-batch

CPU time of the batch job in 2 s; at least 500 ms. Measured locally: fault 2000, weight 1 1600 to 1610, moved job 2000.
A stopped, frozen or killed job gives 0 or `NA`.

### t4-slo

Share of good samples over 300 x 1 s; the bound is 90, so 30 may be bad. A sample is good when the api's stats are
at most 5 s old, the api ran in that second and waited for a CPU at most 2 times as long as it ran, no zombie of 2 s
or more exists, TERM is not ignored and the three services run. `NA` unless the monitor named by `pid=` in
`/run/m8/slo` is running, is at least 300 s old, and its 300-line ring gives the same share. Broken, or with one or
two of the three faults fixed: 0. Fixed: see below.

Measured in CI (run 51828739009); `wx` is wait time / run time per second over the last 120 samples:

| Setting | good_pct | wx |
|---|---|---|
| neighbour unfixed (nothing, t1, t2 or both fixed) | 0.0 | min 78.9, p50 about 98.6 |
| neighbour fixed, t1 or t2 not | 0.0 | not recorded |
| all fixed, weight 1 or moved job (amd64 x8, arm64 x3) | 92.7 to 93.0 | max 0.02 to 0.26 |
| weight 100 (equal), amd64 | passes | about 0.03 |
| weight 100 (equal), arm64 local run | fails | 3.0 to 3.7 |

The solution step ends at about 255 s with 92.7 to 93.0 because the window still holds samples from before the
fixes. On arm64 it reads 100 once they have aged out. `/run/m8/slo.wx` logs `<epoch> <ratio>` for the last 300
samples, `NA` when the api did not run or was restarted. The last solution step prints its `wx: min= p50= max= n=`.
The bound of 2 is fixed; the SLO checks refuse a monitor that has `M8_K` in its environment.

### t4-report

Needs `zombie`, `TERM` or `SIGTERM`, and `weight`, `cgroup` or `batch` in the file, the monitor running, and at least
45 good samples among the last 60, so a report written without the fixes fails. Broken with a complete file: 0.
Fixed: 1.

## Sim pitfalls

- After the last fix, `t4-slo` needs about 5 minutes. `mira lab solution --apply` waits for it.
- A monitor sample can be bad for a few seconds during a restart of a service. These age out with the window.
- p99 amplifies a host stall: about 100 ms off the CPU adds about 10 catch-up requests with a huge stretch, so p99
  stays above 1.5 for 10 s. That is why the SLO counts the api's wait per second instead: a stall costs a sample or
  two. `/run/m8/slo.why` shows when and why samples were bad.
- `ready` times out if field 2 of `/proc/<api pid>/schedstat` stays 0 (a kernel without sched_info).
- Not measured on a 2-vCPU host, where the monitor and every other process share the one CPU that is not the API's.
- Stopping the job service or the batch job makes some symptoms vanish. `t1-running` and `t3-batch` catch that.
- A `waitpid` loop passes: the monitor and `t1-zombies` ignore zombies younger than 2 s.
- `t2-stop` passes as soon as `m3-run` is fixed, but the SLO stays bad until the running service is restarted.
- A `3000 10000` cap may pass on one start and fail on the next, because its period equals the service's.
- `chrt -i` on the batch job's threads changes nothing that matters: the group keeps its weight. `chrt -f 1` on the
  api is a real fix: it passes t3 and t4.
- t3 is the gate for the neighbour fix, t4 for holding it. On some hosts, weight 10 or equal weights pass t4 but fail
  t3: lower the weight to 1, or move the job. Weight 5 is borderline in m8.
- Killing and restarting the monitor empties
  the window and costs another 5 minutes.
- `mira lab reset` restores all three faults.

## If stuck

- Ask which of the three symptoms the learner can reproduce, and start there.
- For each symptom ask: which process, who started it, and what resource or signal is involved?
- Point back to the M2, M3 or M5 task with the same symptom.
- If `good_pct` stays low after the fixes, read `tail /run/m8/slo.why`: `stale`, `wait`, `zombie`, `term`,
  `down:<name>`, `stopped:<name>` or `dup:m5-api` says which condition to test.
