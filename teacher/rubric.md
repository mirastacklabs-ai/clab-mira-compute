# Linux Compute: rubric

Levels are cumulative. Pass = 1, merit = 2, distinction = 3, not met = 0, per criterion. A lab's grade is the lowest level across its criteria.

- Pass needs `mira lab check` to pass for the listed checks and the listed files in `/root/results`.
- Merit and distinction are graded by the instructor from the results files and a short spoken or written explanation. Do not require extra keys in results files.
- A solution applied with `mira lab solution --apply` earns 0.
- Collect results before `mira lab stop` (see [instructions](instructions.md)).

## M1: `m1-process-lifecycle`

Checks: `t1-tree`, `t1-init`, `t2-reap`. Results: `m1-tree.txt`, `m1-reap.txt`.

| Criterion | Pass | Merit | Distinction |
|---|---|---|---|
| Diagnosis (t1) | Tree file has all five `m1-*` lines and `init_comm=tini` (`t1-tree`, `t1-init`) | Draws the tree and says which process is whose parent from `PPid:` | Explains which names came from `prctl` and which from `exec`, and why PID and PPID survive `exec` |
| Action (t2) | SIGTERM to a leaf; `m1-reap.txt` matches `reaped.log` (`t2-reap`) | Says how the worker learned of the death (`waitpid`, signal 15) | Contrasts death by signal with exit status, and predicts what SIGKILL would log |
| Explanation | Names parent and child | Describes the fork, exec, wait, exit cycle | Explains orphan adoption by PID 1 and why a container needs `tini` |

## M2: `m2-zombies`

Checks: `t1-parent`, `t2-zombies`, `t2-running`. Results: `m2-parent.txt`.

| Criterion | Pass | Merit | Distinction |
|---|---|---|---|
| Diagnosis (t1) | `parent_pid`, `parent_comm=m2-spawner`, `zombie_pid`, `zombies` saved (`t1-parent`) | Shows the `Z` state and PPID output that led there | Explains why zombies carry the parent's name and why the count stops at the cap of 40 |
| Fix (t2) | `zombies_max=0` and `jobs_delta` at least 2 (`t2-zombies`, `t2-running`) | Fixes the source, rebuilds and restarts; says why the old zombies vanished | Compares `SIG_IGN` with a `WNOHANG` loop, including placement and lost exit statuses |
| Explanation | Says a zombie is already dead | Says why `kill -9` has no effect | Covers `SIGCHLD`, adoption by `tini` and the real limits (`pids.max`, `pid_max`) |

## M3: `m3-signals`

Checks: `t1-diag`, `t2-sigign`, `t2-stop`. Results: `m3-diagnosis.txt`.

| Criterion | Pass | Merit | Distinction |
|---|---|---|---|
| Diagnosis (t1) | `ignored`, `culprit` and the real `sigign` mask saved (`t1-diag`) | Decodes the mask by bit number | Explains why the K&R idiom in `m3-svc` keeps the inherited ignore |
| Fix (t2) | `term_ignored=0` and `stop_ms` under 5000 (`t2-sigign`, `t2-stop`) | Removes only the TERM ignore, restarts, shows `clean_exit=1`; service left running | Shows `SigCgt` now has bit `0x4000` and explains what the drain protects |
| Explanation | Says TERM was ignored | Says ignores survive `exec`, handlers do not | Relates to `nohup`, service wrappers and SIGTERM then SIGKILL timeouts |

## M4: `m4-load-vs-cpu`

Checks: `t1-cause`, `t2-dstate`, `t2-supervisor`. Results: `m4-cause.txt`.

| Criterion | Pass | Merit | Distinction |
|---|---|---|---|
| Diagnosis (t1) | `state=D`, `meaning`, `parent=m4-flusher` and a worker `pid` saved (`t1-cause`) | Also records `count`, `wchan`, `load1`, `cpu_idle_pct` and reads them together | Explains why idle CPUs and load about 6 higher agree, and that load is VM-wide |
| Fix (t2) | No `D` tasks and no supervisor (`t2-dstate`, `t2-supervisor`) | Stops the supervisor first and says why | Explains why TERM failed and KILL worked, and when KILL would not |
| Explanation | Says D is uninterruptible sleep | Says load counts runnable and D tasks | Contrasts the lab's vfork wait with real block I/O or NFS stalls |

## M5: `m5-noisy-neighbour`

Checks: `t1-diag`, `t2-p99`, `t2-batch`. Results: `m5-diagnosis.txt`.

| Criterion | Pass | Merit | Distinction |
|---|---|---|---|
| Diagnosis (t1) | `hog_comm`, `hog_cgroup`, `hog_weight`, `shared_cpu` saved (`t1-diag`) | Shows how affinity and cgroup were found | Computes the expected shares (100 against 10000) before fixing |
| Fix (t2) | p99 stretch at most 1.5 and batch at least 500 ms in 2 s (`t2-p99`, `t2-batch`) | Picks a fix and states its trade-off; reports p99 before and after | Compares weight, quota, idle and pinning with `cpu.stat` or p99 evidence |
| Explanation | Says the batch job was taking the CPU | Says weights matter only under contention | Says why the weight needed depends on kernel and CPU count and why per-task policy does not rank cgroups |

## M6: `m6-syscall-tracing`

Checks: `t1-diag`, `t1-report`, `t2-diag`. Results: `m6-report-diag.txt`, `m6-report.txt`, `m6-worker.txt`.

| Criterion | Pass | Merit | Distinction |
|---|---|---|---|
| Diagnosis (t1) | `blocking_syscall`, `errno`, `path` saved (`t1-diag`) | Shows the retry interval from `strace -tt` | Explains `open` versus `openat` and the cost of tracing |
| Fix (t1) | The running app keeps rewriting a `status=ok` report (`t1-report`) | Creates the config and watches the next retry succeed, no restart | Suggests what the program should have logged |
| Diagnosis (t2) | `futex`, `threads_blocked` 2 or 3, deadlock cause saved (`t2-diag`) | Shows each thread's `wchan` or syscall and tells main from the two lockers | Draws the A and B lock cycle and proposes a single lock order |
| Explanation | Says what each program waits for | Separates a retry loop from a blocked wait | Says why a restart cannot fix the deadlock |

## M7: `m7-perf-flamegraphs`

Checks: `t1-hot`, `t1-flame`, `t2-output`, `t2-speedup`. Results: `m7.perf.data`, `m7-flame.svg`, `m7-hot.txt`.

| Criterion | Pass | Merit | Distinction |
|---|---|---|---|
| Profile (t1) | `hot_function=normalize_key` and a valid flame graph (`t1-hot`, `t1-flame`) | Explains `self_pct` and reads the graph width correctly | Explains why inlined `strlen` shows as `normalize_key` self time |
| Fix (t2) | Same checksum and speedup at least 10 (`t2-output`, `t2-speedup`) | Explains the O(n²) cost and states measured `ns_per_op` before and after | Profiles again and names the next hottest function |
| Explanation | Says the function was slow | Says why the compiler could not hoist `strlen` | Discusses sampling versus tracing and `cpu-clock` without a PMU |

## M8: `m8-troubleshooting`

Checks: `t1-zombies`, `t1-running`, `t2-sigign`, `t2-stop`, `t3-p99`, `t3-batch`, `t4-slo`, `t4-report`. Results: `m8-incident.txt` (earlier diagnosis files are optional evidence).

| Criterion | Pass | Merit | Distinction |
|---|---|---|---|
| Triage | Finds all three faults | Records a tool for each cause in `detected_by` | Shows an order of attack and what was ruled out |
| Fixes (t1–t3) | Six checks pass, services still running | Verifies each fix before the next | Explains the side effects each shortcut would have had |
| SLO (t4) | `slo_good_pct` at least 90 (`t4-slo`) | Explains the conditions of a good sample, using `slo.why`, including wait at most 2 times run time | Explains the 300 s window and the budget of 30 bad samples |
| Report (t4) | `cause_1`–`cause_3`, `fix_1`–`fix_3`, `detected_by` saved (`t4-report`) | Each cause states a mechanism, not a symptom | Adds prevention or alerting for each cause |
