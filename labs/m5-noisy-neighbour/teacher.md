# M5 teacher notes

## Learning goals

- Say how CPUs have run queues and how to see and set a task's CPU affinity.
- Read a cgroup v2 hierarchy: which group a process is in, and its `cpu.weight`, `cpu.max` and `cpu.stat`.
- Say the difference between a share (`cpu.weight`), a cap (`cpu.max`) and a priority inside a group (`nice`,
  `SCHED_IDLE`).
- Protect a latency-sensitive service from a batch job without stopping the job, and prove it with a measurement.

## Concepts by task

- t1: run queue per CPU, affinity, `/proc/<pid>/cgroup`, weights.
- t2: shares apply only under contention; the group is scheduled before the tasks in it; caps and their periods;
  stretch as a latency ratio.

The stretch metric: a request's time divided by its CPU time. It starts when the request starts, unless the
request had to wait more than 5 ms for the CPU; then it starts when the request was due, and requests that fell due
meanwhile are counted as well. Without that, a service that gets almost no CPU but runs each request in one go
would read 1.0.

## Checks

Measured on colima-mira (arm64, kernel 7.3, 8 CPUs), 5 rounds, each with freshly started apps, about 11 s per
setting. `batch_cpu_ms` is per 2 s. amd64 has not been measured.

| Batch setting | p99 stretch | batch_cpu_ms | Passes t2 |
|---|---|---|---|
| weight 10000 (fault) | 522 to 821 | 2000 | no |
| weight 100 (equal) | 4.70 to 5.15 | 1600 to 1610 | no |
| weight 10 | 1.00 | 1600 to 1610 | yes |
| weight 5 | 1.00 | 1600 to 1610 | yes |
| weight 1 (solution) | 1.00 | 1600 to 1610 | yes |
| `cpu.max` 3000 10000 | 1.00 to 3.66 | 600 | not reliably |
| `cpu.max` 50000 100000 | 23.7 to 26.3 | 1000 | no |
| `chrt -i`, weight 10000 | 550 to 720 | 1990 to 2000 | no |
| moved to CPU 2 | 1.00 | 1530 to 1560 | yes |

The original design expected equal weights to give about 2, a fixed p99 of 1.05 to 1.2 and a broken p99 in the
tens. The values above replace those.

### t1-diag

Needs `hog_comm=m5-batch`, `hog_cgroup` equal to `/batch` or the live cgroup of `m5-batch`, `hog_weight` equal to
10000 or to that group's current weight, and `shared_cpu` equal to the CPU the apps started on (`/run/m5/cpu`) or
that of the running `m5-api`, so a correct diagnosis still passes after a fix. It fails if either app is not running. Measured:
`diag_ok=0` before, `diag_ok=1` after.

### t2-p99

Passes at 1.5 or less. It waits for the service to rewrite `/run/m5/stats`, so a hand-written file or a stopped
service gives `NA`, as does a window of fewer than 500 requests. Values are in the table: worst fixed 1.00, best
broken 522.

### t2-batch

Needs at least 500 ms of CPU for `m5-batch` in 2 s. Broken: 2000. Fixed with weight 1: 1600 to 1610. A stopped,
frozen or killed job gives 0 or `NA`.

## Sim pitfalls

- The broken p99 is in the hundreds, not a small factor: the service falls behind and requests queue.
- A `3000 10000` cap may pass on one start and fail on the next, because its period equals the service's.
- Another busy program on CPU 1 (a second copy of this lab) changes the numbers. Run one at a time.
- The p99 window holds 1000 requests, so give a change about 10 seconds.

## If stuck

- Ask which processes are busy, and on which CPU each may run.
- Ask what the two weights add up to, and what fraction the service gets of it.
- If a cap or `chrt` did not help, ask what is scheduled first: the group or the thread.
