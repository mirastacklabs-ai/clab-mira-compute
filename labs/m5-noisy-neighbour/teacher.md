<!-- session-rules:begin -->
<!-- markdownlint-disable-next-line MD041 -->
## Session rules for this course

Follow these in every turn of this lab. They are for you, not for reading out.

1. **Before every `stop_lab`:** `show` `ls /root/results` again in that turn, even if listed earlier; if files, give `docker cp clab-mira-compute-<lab-id>-node:/root/results ./<learner>-<lab-id>` (macOS: `docker --context colima-mira-lab cp ...`) and wait for "done" or "not needed". Stopping deletes them.
2. **"Resume" or "continue"** means the `resume` tool, never `start_lab`: a fresh node fails work already done.
3. **First "just tell me":** `next_hint` and the next ladder step only; the full answer waits for the second ask.
4. **Never call `demo_fix`, `apply`, `reset_lab` or `redo_task` silently.** Write this to the learner first, then call: "I will run ...: it changes ..., the task will count as assisted, and it takes <time>." Time: a few seconds (M8 t4: 4 to 6 minutes). No text before the call means they cannot say no.
5. **What `show` cannot read:** give the command, ask them to paste the output, and never predict the value: a guess reads as fact.
6. **Never name a culprit, PID role, fix value or answer** before the learner has found it, even in passing (rule 3's second ask excepted): finding it is the lab.
7. **Claim only what a tool call ran and returned:** the learner acts on it.
8. **VM:** `mira vm up` and `mira vm down`; never advise `colima`, which can break other labs.
<!-- session-rules:end -->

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

This lab runs without telemetry, so there is no board and `query_metrics` has nothing: its timing margin needs a quiet
VM.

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

Measured on colima-mira-lab (arm64, kernel 6.8.0-117, 4 CPUs):

| Batch setting | p99 stretch | Passes t2 |
|---|---|---|
| weight 10000 (fault) | 106 to 117 | no |
| weight 1000 | 12.49 | no |
| weight 300 | 5.49 | no |
| weight 200 | 4.49 | no |
| weight 150 | 2.50 | no |
| weight 120 | 1.00 | yes |
| weight 100 (equal) | 1.00 in 10 of 10 readings over 5 rounds; 1.50 on one other fresh start | mostly |
| weight 1 (solution), batch keeps 79.7% | 1.00 | yes |
| `chrt -a -i`, weight 10000 | 107 to 109 | no |

How far the batch group's weight must drop depends on the kernel's scheduler and the CPU count: equal weights failed
on 7.3 with 8 CPUs and mostly met the target on 6.8 with 4. Have the learner measure it. On the fresh start that read
1.50, `lab check` failed `t2-p99` once.

The original design expected equal weights to give about 2, a fixed p99 of 1.05 to 1.2 and a broken p99 in the
tens. The measurements above replace those.

### t1-diag

**Proves:** the learner found the job that competes for the api's CPU, its cgroup, that cgroup's weight and the CPU.

**Evidence:** `show` `pidstat -u -w 1 3` (`%CPU`, `%wait`, `CPU` columns), `mpstat -P ALL 1 1`, `ps -eo
pid,psr,cls,ni,comm`, then `cat /proc/<pid>/cgroup`, `cat /proc/<pid>/status` (`Cpus_allowed_list`) and `cat
/sys/fs/cgroup/batch/cpu.weight` with the group the process names.

**Ask:** "Which processes are allowed to run on the CPU the api runs on, and how would you check that?"

**Misconceptions:** "The machine has free CPUs, so the api cannot be starved" (both are pinned to one). Reading `nice`
values and stopping there: the group is scheduled before the tasks in it. Giving the process's weight instead of its
cgroup's.

**Ladder:**

1. Look with `show`: `pidstat -u -w 1 3`, then the status and cgroup of the busy process.
2. Ask them to run `cat /run/m5/stats` and `taskset -pc <pid>` for both apps, and to paste the output.
3. Nudge: "Two programs want one CPU. What does the kernel use to decide how to split it here?"
4. Hint 1 (`next_hint` for `t1-diag`).
5. Hint 2.
6. Last step before the answer: they have both PIDs; let them read each PID's `cgroup` file and the `cpu.weight`
   of the directory it names, and fill in the four lines themselves.
7. For "just tell me": core's rule 6.

**Details:**

Needs `hog_comm=m5-batch`, `hog_cgroup` equal to `/batch` or the live cgroup of `m5-batch`, `hog_weight` equal to
10000 or to that group's current weight, and `shared_cpu` equal to the CPU the apps started on (`/run/m5/cpu`) or
that of the running `m5-api`, so a correct diagnosis still passes after a fix. It fails if either app is not running.
Measured:
`diag_ok=0` before, `diag_ok=1` after.

### t2-p99

**Proves:** the api now gets the CPU when it wants it: its p99 stretch, as the service itself measures it, is at most
1.5.

**Evidence:** Learner runs `cat /run/m5/stats` for p99. With `show`: `cat /sys/fs/cgroup/batch/cpu.weight`, `cat
/sys/fs/cgroup/api/cpu.weight`, `pidstat -u 1 3` (`%wait` of `m5-api`), `cat /proc/<pid>/schedstat` twice (run time and
wait time of the thread) and `cat /sys/fs/cgroup/batch/cpu.stat`. For a `cpu.max` cap, read `batch/cpu.stat`.

**Ask:** "Both groups want the CPU. With their two weights, what fraction does the service get? Is that enough?"

**Misconceptions:** "Equal shares give the api priority" (they can meet the target on some kernels and CPU counts, but
rank neither group; measure). "`nice` or `chrt -i` on the batch job is enough": both act
inside its group. "A cap is the same as a low share": a cap limits how much batch runs, not who runs first. Reading p99
right after the change, before the window has refreshed.

**Ladder:**

1. Look with `show`: both `cpu.weight` files, and `cpu.stat` of `batch` if they set a cap.
2. Ask them to run `cat /run/m5/stats` about 10 s after their last change and to paste it. For a policy change,
   also `chrt -p <pid>`.
3. Nudge: "What is scheduled first here, the group or the thread? Where does your change act?"
4. Hint 1 (`next_hint` for `t2-p99`).
5. Hint 2.
6. Last step before the answer: the control is the batch cgroup's own weight file; ask them what share the api
   needs (2 ms in every 10) and let them choose a number, then measure.
7. For "just tell me": core's rule 6.

**Details:**

Passes at 1.5 or less: the lowest p99 read in 30 s, stopping at the first at or below 1.5, so a failing check takes
about 30 s. One disturbance on the host stays in the 1000-request window for about 10 s and would fail a single
reading. It waits for the service to rewrite `/run/m5/stats`, so a hand-written file or a stopped service gives
`NA`, as does a window of fewer than 500 requests. A setting that reads near the line (a `cpu.max` cap) passes if
any reading in the 30 s is at or below 1.5.

Measured on CI (kernel 7.0, 4 CPUs, amd64 and arm64, 10 runners each): fixed with weight 1, 3600 readings from 1.00
to 1.05; fault, 600 readings from 148 to 178. Rare single spikes of fixed runs (6.87 once) were seen in earlier CI
runs. On the other kernels: worst fixed 1.00, best broken 522 on 7.3 and 106 on 6.8.

### t2-batch

**Proves:** the api was protected without stopping the batch job: it still gets CPU.

**Evidence:** `show` `ps -eo pid,stat,comm` (not `T` or `Z`), `pidstat -u 1 3`, `cat /sys/fs/cgroup/batch/cpu.stat`
twice (`usage_usec` must grow) and `cat /sys/fs/cgroup/batch/cpu.max`. The frozen state is in `cgroup.freeze`, which the
learner reads.

**Ask:** "How would you show the owner of that job that it is still making progress?"

**Misconceptions:** "Killing it is the quickest fix" (the work is lost). "Frozen is not stopped": both fail the check.

**Ladder:**

1. Look with `show`: the job's state in `ps` and `usage_usec` in `cpu.stat`, twice.
2. Ask them to run `cat /sys/fs/cgroup/batch/cgroup.freeze` and to paste the output.
3. Nudge: "Is the job slowed, or is it not running at all? Which number would tell?"
4. Hint 1 (`next_hint` for `t2-batch`).
5. Hint 2.
6. Last step before the answer: whatever stops it (a signal, the freezer or a very small cap) is what they
   have to undo; ask which one they used.
7. For "just tell me": core's rule 6.

**Details:**

Needs at least 500 ms of CPU for `m5-batch` in 2 s. Broken: 2000. Fixed with weight 1: 1600 to 1610. A stopped,
frozen or killed job gives 0 or `NA`.

## Learner runs

`show` cannot read these. Ask the learner to run the exact command on the node and paste the output. Never guess
what it holds, and never say you ran it.

| Command | Gives |
|---|---|
| `cat /run/m5/stats` | `p99_stretch`, `p50_stretch`, `n`, timestamp |
| `taskset -pc <pid>` | the CPUs a process may use (`show` also has `Cpus_allowed_list` in `/proc/<pid>/status`) |
| `chrt -p <pid>` | the scheduling policy (`show` also has `policy` in `/proc/<pid>/sched`: 0 normal, 5 idle) |
| `cat /sys/fs/cgroup/batch/cgroup.freeze` | whether the group is frozen |

## Sim pitfalls

- The broken p99 is in the hundreds, not a small factor: the service falls behind and requests queue.
- A `3000 10000` cap may pass on one start and fail on the next, because its period equals the service's.
- Another busy program on CPU 1 (a second copy of this lab) changes the numbers. Run one at a time.
- The p99 window holds 1000 requests, so give a change about 10 seconds.

## If stuck

- Ask which processes are busy, and on which CPU each may run.
- Ask what the two weights add up to, and what fraction the service gets of it.
- If a cap or `chrt` did not help, ask what is scheduled first: the group or the thread.
