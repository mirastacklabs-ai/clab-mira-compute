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

The service's p99 stretch over its last 1000 requests; `NA` while fewer than 500 requests are in the window.

| Batch setting | p99 stretch (this lab) | batch_cpu_ms | Passes |
|---|---|---|---|
| weight 10000 (fault) | 475 to 819 | 2000 | no |
| weight 100 (equal) | 4.67 to 7.10 | 1600 to 1680 | no |
| weight 10, 5 or 1 | 1.00 | 1600 to 1610 | yes |
| moved to another CPU | 1.00 to 1.01 | 2000 | yes |
| `cpu.max` 3000 10000 | 1.00 here, up to 3.66 in M5 | 600 to 610 | not reliably |
| `chrt -i`, weight 10000 | 654 to 894 | 2000 | no |

### t3-batch

CPU time of the batch job in 2 s; at least 500 ms. Values are in the table. A stopped, frozen or killed job gives 0
or `NA`.

### t4-slo

Share of good samples over 300 x 1 s; the bound is 90, so 30 may be bad. `NA` unless the monitor named by `pid=` in
`/run/m8/slo` is running, is at least 300 s old, and its 300-line ring gives the same share. Broken, or with only one
of the three faults fixed: 0. Fixed: 100 in most runs; on a busy host one run stayed under 99 for 400 s after the
fixes (value not recorded), which is why the bound is 90 and not 99. One p99 hiccup costs about 10 samples.

### t4-report

Needs `zombie`, `TERM` or `SIGTERM`, and `weight`, `cgroup` or `batch` in the file, the monitor running, and at least
45 good samples among the last 60, so a report written without the fixes fails. Broken with a complete file: 0.
Fixed: 1.

## Sim pitfalls

- After the last fix, `t4-slo` needs about 5 minutes. `mira lab solution --apply` waits for it.
- A monitor sample can be bad for a few seconds during a restart of a service. These age out with the window.
- The p99 covers 10 s, so one short hiccup of a busy host turns about 10 samples bad. The budget of 30 takes two or
  three of those. `/run/m8/slo.why` shows when and why samples were bad.
- Not measured on a 2-vCPU host, where the monitor and every other process share the one CPU that is not the API's.
- Stopping the job service or the batch job makes some symptoms vanish. `t1-running` and `t3-batch` catch that.
- A `waitpid` loop passes: the monitor and `t1-zombies` ignore zombies younger than 2 s.
- `t2-stop` passes as soon as `m3-run` is fixed, but the SLO stays bad until the running service is restarted.
- A `3000 10000` cap may pass on one start and fail on the next, because its period equals the service's.
- `chrt -i` on the batch job's threads changes nothing that matters: the group keeps its weight.
- Killing and restarting the monitor empties
  the window and costs another 5 minutes.
- `mira lab reset` restores all three faults.

## If stuck

- Ask which of the three symptoms the learner can reproduce, and start there.
- For each symptom ask: which process, who started it, and what resource or signal is involved?
- Point back to the M2, M3 or M5 task with the same symptom.
- If `good_pct` stays low after the fixes, read `tail /run/m8/slo.why`: `p99`, `zombie`, `term`, `down:<name>` or
  `stopped:<name>` says which condition to test.
