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

# M8 teacher notes

Name no fault before the learner reaches it: the ticket gives symptoms only. Work one symptom at a time, each
with the ladder of its checks below. Everything in this file is for you, not for reading out.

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

**Proves:** the process table no longer collects dead entries (ticket symptom: the table grows).

**Evidence:** `show` `ps -eo pid,ppid,stat,etime,comm` (read twice: count of entries and their `STAT`), `pstree -p`,
`top -b -n1` (the task totals line). The board's (if the lab has telemetry) fork rate shows churn, not the dead entries.

**Ask:** "Your ticket says the table grows. Which column of `ps` would tell you what kind of entries are new?"

**Misconceptions:** "Kill them" (they are already dead). "Kill the parent": the service goes with it. Thinking they use
CPU or memory.

**Ladder:**

1. Look with `show`: `ps -eo pid,ppid,stat,etime,comm`.
2. If they want the source, it is in `/root/m8-troubleshooting-src`, which `show` cannot read: ask them to paste
   the part they are looking at.
3. Nudge: "Who is the parent of the new entries, and what is it not doing?"
4. Hint 1 (`next_hint` for `t1-zombies`).
5. Hint 2.
6. Last step before the answer: they have the parent's name; point to their M2 work and ask where in its loop or
   setup the parent should deal with a finished child, then rebuild and restart.
7. For "just tell me": core's rule 6.

**Details:**

Highest number of zombies at least 2 s old in 3 samples. Broken: 5 to 40, rising to the cap. Fixed: 0.

### t1-running

**Proves:** the fix did not take the job service away: it still runs jobs.

**Evidence:** `show` `ps -eo pid,stat,etime,comm` (the spawner alive, not `T`). The job count is in `/run/m2/jobs`,
which the learner reads twice.

**Ask:** "How would you prove to the owner that jobs still run after your change?"

**Misconceptions:** "No zombies, so it works": a stopped service has none either. A failed build leaves the old program
in place.

**Ladder:**

1. Look with `show`: the service's state and start time in `ps`.
2. Ask them to run `cat /run/m2/jobs` twice, a few seconds apart, and to paste both.
3. Nudge: "Did the number move? If not, is the service there, and did the build succeed?"
4. Hint 1 (`next_hint` for `t1-running`).
5. Hint 2.
6. Last step before the answer: ask them to check the output of `make` and of `m2-ctl restart`, and to start the
   service if it is not there.
7. For "just tell me": core's rule 6.

**Details:**

Increase of `jobs=` in 2 s. Broken: 3 or 4, then 0 once the cap of 40 is reached. Fixed: 4.

### t2-sigign

**Proves:** the service that is running now would accept a request to stop (ticket symptom: deploys hang on stop).

**Evidence:** `show` `ps -eo pid,ppid,etime,comm` for the PID, then `cat /proc/<pid>/status` (`SigIgn`, `SigCgt`). Bit
14 is `SIGTERM`. The board (if the lab has telemetry) shows no signal state.

**Ask:** "A stop command sends a signal. What can a process do with a signal it receives?"

**Misconceptions:** "The service has a bug in its handler" without reading the masks. "Fixing the file fixes the running
process": dispositions stay as they are until a new process starts. `SIGKILL` is not the fix.

**Ladder:**

1. Look with `show`: the `Sig` lines in the service's `status`.
2. Ask them to run `time m3-ctl stop` (then `m3-ctl start`) and to paste the output. The launcher is not readable
   by `show`: once they know which program starts the service, ask them to paste it.
3. Nudge: "Which bit of `SigIgn` is set, and did the service itself set it, or did it start that way?"
4. Hint 1 (`next_hint` for `t2-sigign`).
5. Hint 2.
6. Last step before the answer: what a parent ignores stays ignored across `exec`; ask them which line of the
   launcher does that, and what to restart after the change.
7. For "just tell me": core's rule 6.

**Details:**

Bit 14 of `SigIgn` of the oldest `m3-svc`. Broken: 1. Fixed: 0.

### t2-stop

**Proves:** a newly launched instance stops cleanly, so the next deploy will too.

**Evidence:** Learner runs `time m3-ctl stop` then `m3-ctl start`. With `show`: `ps -eo pid,etime,comm` (a young PID
means a new process) and its `SigIgn`.

**Ask:** "You changed something. Which processes already have it, and which will?"

**Misconceptions:** "The check passes, so the running service is fine": the check starts its own copy. Leaving the
service stopped.

**Ladder:**

1. Look with `show`: the age of the service's process and its `SigIgn`.
2. Ask them to run `time m3-ctl stop; m3-ctl start` and to paste the timing.
3. Nudge: "Does a new instance start with a different mask from the old one?"
4. Hint 1 (`next_hint` for `t2-stop`).
5. Hint 2.
6. Last step before the answer: ask them to look again at what runs before `exec` in the launcher, then to start
   a new instance and time its stop.
7. For "just tell me": core's rule 6.

**Details:**

Time for a probe instance to stop. Broken: 99999 (no clean exit). Fixed: 1114 to 1153 ms.

### t3-p99

**Proves:** the api gets the CPU when it wants it (ticket symptom: the API is slow).

**Evidence:** Learner runs `cat /run/m5/stats`. With `show`: `mpstat -P ALL 1 1`, `pidstat -u 1 3` (`%wait`, `CPU`),
`cat /proc/<pid>/status` (`Cpus_allowed_list`), `cat /proc/<pid>/cgroup`, `cat /proc/<pid>/schedstat` twice and the
`cpu.weight` files. The board (if the lab has telemetry) shows CPU and CPU PSI, not p99 and not the nested groups.

**Ask:** "The api needs little CPU. What could still make it wait, and how would you see that waiting?"

**Misconceptions:** "There are free CPUs, so CPU is not the problem." "Equal weights are enough" (they are on some kernels and CPU counts, but rank neither group; measure). "`chrt -i` on the
other job fixes it." Taking a good SLO number as proof of this fix.

**Ladder:**

1. Look with `show`: `pidstat -u 1 3`, then the status and cgroup of the api and of whatever shares its CPU.
2. Ask them to run `cat /run/m5/stats`, and `taskset -pc <pid>` for both, and to paste the output.
3. Nudge: "How is the CPU divided between the two groups those processes are in?"
4. Hint 1 (`next_hint` for `t3-p99`).
5. Hint 2.
6. Last step before the answer: the control is the other group's share, or where that job runs; ask them to pick
   one change, wait 10 s, measure, and go further if it is not enough.
7. For "just tell me": core's rule 6.

**Details:**

The service's p99 stretch over its last 1000 requests, the best read in 30 s (it stops at the first at or below 1.5),
so one host stall does not fail a good fix. `NA` if there is no read with 500 requests in the window.

How far the batch group's weight must drop depends on the kernel's scheduler and the CPU count.

Measured on colima-mira-lab (arm64, kernel 6.8.0-117, 4 CPUs), 5 fresh starts per weight, all three faults injected,
the other two fixed:

| Batch weight | p99 stretch (`t3-p99`) | good_pct (`t4-slo`) | wait / run | Passes t3 and t4 |
|---|---|---|---|---|
| 100 (equal) | 1.00 in 5 of 5 | 100.0 | 0.98 to 1.02 | yes |
| 10 | 1.00 in 5 of 5 | 100.0 | 0.08 to 0.11 | yes |
| 1 (solution) | 1.00 in 5 of 5 | 100.0 | 0.00 to 0.02 | yes |

Measured in CI (run 51828739009); the architecture is given where it was recorded:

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

**Proves:** the other job was not sacrificed: it still runs and gets CPU.

**Evidence:** `show` `ps -eo pid,stat,comm`, `cat /sys/fs/cgroup/batch/cpu.stat` twice (`usage_usec` grows) and
`cpu.max`. The learner reads `cgroup.freeze`.

**Ask:** "The job belongs to someone. How would you show them it still makes progress?"

**Misconceptions:** "Stop it until the incident is over." A frozen group or a tiny cap fails like a kill.

**Ladder:**

1. Look with `show`: the job's state and `usage_usec`, twice.
2. Ask them to run `cat /sys/fs/cgroup/<its group>/cgroup.freeze` and to paste it.
3. Nudge: "Is it slowed down, or not running at all?"
4. Hint 1 (`next_hint` for `t3-batch`).
5. Hint 2.
6. Last step before the answer: ask which of their changes could stop the job altogether, and to undo that one.
7. For "just tell me": core's rule 6.

**Details:**

CPU time of the batch job in 2 s; at least 500 ms. Measured locally: fault 2000, weight 1 1600 to 1610, moved job 2000.
A stopped, frozen or killed job gives 0 or `NA`.

### t4-slo

**Proves:** all three symptoms stayed away long enough: at least 90% of the last 300 samples are good.

**Evidence:** Learner runs `cat /run/m8/slo` and `tail /run/m8/slo.why`. With `show`: `ps -eo pid,ppid,stat,etime,comm`,
`pidstat -u 1 3`, `cat /proc/<pid>/schedstat` of the api twice. The board (if the lab has telemetry) shows CPU PSI and fork rate, not the SLO.

**Ask:** "You fixed it a minute ago. Why can the number over the last 5 minutes still be low?"

**Misconceptions:** "A low number means the fix failed" (old samples). "Restarting the monitor resets it in my favour":
it empties the window. "The SLO passes, so p99 is fine."

**Ladder:**

1. Look with `show`: services running, no dead entries, the api's wait against its run time.
2. Ask them to run `cat /run/m8/slo` and `tail /run/m8/slo.why` and to paste both.
3. Nudge: "What did the newest bad samples fail on, and is that list still growing?"
4. Hint 1 (`next_hint` for `t4-slo`).
5. Hint 2.
6. Last step before the answer: read the newest token in `slo.why` with them and send them back to that symptom's
   ladder; if nothing new appears, ask what `window_s` and the age of the oldest bad sample mean for waiting.
7. For "just tell me": core's rule 6.

**Details:**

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
| weight 100 (equal), arm64 local run, kernel 7.3 (not CI) | fails | 3.0 to 3.7 |

The solution step ends at about 255 s with 92.7 to 93.0 because the window still holds samples from before the
fixes. On arm64 it reads 100 once they have aged out. `/run/m8/slo.wx` logs `<epoch> <ratio>` for the last 300
samples, `NA` when the api did not run or was restarted. The last solution step prints its `wx: min= p50= max= n=`.
The bound of 2 is fixed; the SLO checks refuse a monitor that has `M8_K` in its environment.

### t4-report

**Proves:** the learner can name the three mechanisms and their fixes, on a server that is healthy now.

**Evidence:** `show` `cat /root/results/m8-incident.txt`. The server's health is what `t4-slo` reads: the learner runs
`cat /run/m8/slo`.

**Ask:** "For each symptom: what was the mechanism, and what would someone on call need to know next time?"

**Misconceptions:** Writing symptoms ("server slow") instead of mechanisms. Writing the report before the server is
healthy. Stopping after the loudest fault.

**Ladder:**

1. Look with `show`: the report file.
2. Ask them to run `cat /run/m8/slo` and to paste it.
3. Nudge: "Which of your lines says what was wrong inside the machine, and which only what a user saw?"
4. Hint 1 (`next_hint` for `t4-report`).
5. Hint 2.
6. Last step before the answer: take one symptom and ask for the process state, signal or resource control behind
   it; they write the other two the same way.
7. For "just tell me": core's rule 6.

**Details:**

Needs `zombie`, `TERM` or `SIGTERM`, and `weight`, `cgroup` or `batch` in the file, the monitor running, and at least
45 good samples among the last 60, so a report written without the fixes fails. Broken with a complete file: 0.
Fixed: 1.

## Learner runs

`show` cannot read these. Ask the learner to run the exact command on the node and paste the output. Never guess
what it holds, and never say you ran it. Name no cause until the learner has found it.

| Command | Gives |
|---|---|
| `cat /run/m8/slo` and `tail /run/m8/slo.why` | the SLO window, and what each bad sample failed |
| `cat /run/m5/stats` | the api's p99 stretch |
| `cat /run/m2/jobs` | the job count |
| `time m3-ctl stop`, then `m3-ctl start` | how long a stop takes |
| `taskset -pc <pid>` | the CPUs a process may use (`show` also has `Cpus_allowed_list` in `/proc/<pid>/status`) |
| `cat /sys/fs/cgroup/<group>/cgroup.freeze` | whether a group is frozen |

The sources in `/root/m8-troubleshooting-src` and the launchers in `/usr/local/bin` are also the learner's to read.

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
- t3 is the gate for the neighbour fix, t4 for holding it. Depending on kernel and CPU count, weight 10 or equal weights
  pass both (6.8, 4 CPUs) or fail t3 (CI): then lower the weight to 1, or move the job. Weight 5 was borderline in CI.
- Killing and restarting the monitor empties
  the window and costs another 5 minutes.
- `mira lab reset` restores all three faults.

## If stuck

- Ask which of the three symptoms the learner can reproduce, and start there.
- For each symptom ask: which process, who started it, and what resource or signal is involved?
- Point back to the M2, M3 or M5 task with the same symptom.
- If `good_pct` stays low after the fixes, read `tail /run/m8/slo.why`: `stale`, `wait`, `zombie`, `term`,
  `down:<name>`, `stopped:<name>` or `dup:m5-api` says which condition to test.
