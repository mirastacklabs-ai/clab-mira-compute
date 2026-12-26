# Linux Compute: slide outline

Speaker notes are the blockquotes. In M1–M7 show slides 1–2 before the lab and the rest in the debrief: they give the answer away. In M8 show only slide 1 before the lab.

## Intro

### 1. What this course is

- Eight labs: M1–M8
- Each lab: one node, real processes, a fault or an observation
- You save evidence in `/root/results`

> Set the rule early: diagnose first, change second.

### 2. Real and modelled

- Real: processes, signals, syscalls, `/proc`, cgroup v2, `perf`
- Limited: no NUMA; absolute CPU numbers depend on the VM
- All containers share one VM kernel

> This is why checks use ratios and per-process facts, never VM-wide load.

## M1: Process lifecycle

### 1. fork, exec, wait, exit

- `fork` copies the process; `exec` replaces the program
- A child's end is collected by the parent with `wait`
- PID, PPID, command name

> Ask the class which of PID, PPID and name change across `exec`.

### 2. The /proc view

- `ps -eo pid,ppid,stat,comm`, `pstree -p`
- `/proc/<pid>/status`: `Name`, `PPid`
- `/proc/1/comm`

> The tools are formatters over `/proc`.

### 3. The workload

- `m1-root` forks two `m1-worker`
- Each worker forks a child that `exec`s `m1-leaf`
- Workers reap with `waitpid` and restart the leaf

> The workers renamed themselves with `prctl`; the leaf's name came from `exec`.

### 4. Reading the tree

- Root, two workers, two leaves
- PID 1 is `tini`
- A container has its own PID namespace

> The PIDs are the container's view, not the VM's.

### 5. Watching a death

- `kill -TERM <leaf>`
- `/run/m1/reaped.log`: `signal=15`, `by=<worker>`
- A new leaf appears after 1 s

> The parent learns how the child died: by signal or by exit status.

### 6. Takeaway

- Every process has a parent who is told when it ends
- PID 1 adopts orphans
- M2 is what happens when nobody waits

> Bridge to zombies.

## M2: Zombies and orphans

### 1. What a zombie is

- A finished child whose parent has not called `wait`
- Holds only a PID and an exit status
- No memory, no CPU, nothing to kill

> It is a row in the process table waiting to be read.

### 2. How it shows

- `STAT` is `Z`, name followed by `<defunct>`
- The `PPID` column names who should wait
- `/proc/<pid>/status`: `State: Z (zombie)`

> Zombies keep the spawner's name because the job never calls `exec`.

### 3. The fault

- `m2-spawner` forks a job every 500 ms and never waits
- Capped at 40 children in the table to protect the VM
- A real leak runs until `pids.max` or `pid_max`

> The cap is a lab safety measure, not Linux behaviour.

### 4. Diagnosis path

- List `Z` processes
- Follow their PPID
- Confirm `kill -9` changes nothing

> Let someone say why the signal has no effect: there is no running code.

### 5. The fix

- `signal(SIGCHLD, SIG_IGN)`, or `waitpid(-1, NULL, WNOHANG)` inside the `for` loop
- Rebuild, `m2-ctl restart`
- Old zombies are adopted by `tini` and reaped

> A `WNOHANG` loop placed before the main loop runs once and reaps nothing useful.

### 6. Takeaway

- Fix or remove the parent
- Keep the service running
- PID 1 must reap: that is why containers use `tini`

> Killing the service is not a fix; a check enforces that.

## M3: Signals

### 1. Dispositions

- Default, ignore, or handle
- `SIGTERM` can be caught; `SIGKILL` cannot
- Graceful shutdown: drain, record, exit 0

> SIGTERM is a request.

### 2. Reading the masks

- `SigIgn`, `SigCgt`, `SigBlk` in `/proc/<pid>/status`
- Bit n−1 is signal n
- SIGTERM 15 is `0x4000`

> Decode one mask on the board.

### 3. Inheritance

- `fork` copies dispositions
- `exec` resets handlers to default but keeps ignores
- `nohup` relies on this

> This is the whole trick of the lab.

### 4. The fault

- `m3-run` does `trap '' TERM HUP` and then `exec`
- `m3-svc` keeps an inherited ignore
- `m3-ctl stop` hangs 5 s, then forces a kill

> The idiom in the service is correct C from the K&R book; the launcher is the bug.

### 5. The fix

- Remove TERM from the trap in `m3-run`
- `m3-ctl restart`
- Stop takes about 1 s and writes `clean_exit=1`

> Leave the service running.

### 6. Takeaway

- Check the masks before blaming the code
- Look up the process tree for who set them
- A forced kill loses in-flight work

> Ask where this appears in real service managers and shell wrappers.

## M4: Load average vs CPU %

### 1. What load counts

- Runnable tasks and uninterruptible (D) tasks
- 1, 5 and 15 minute damped averages
- It is not a percentage

> High load with idle CPUs is not a contradiction.

### 2. The tool view

- `uptime`, `/proc/loadavg`
- `mpstat 1 3`, `pidstat 1 3`
- `ps -eo pid,ppid,stat,wchan:32,comm`

> Load here is VM-wide, so it includes other containers.

### 3. The fault

- `m4-flusher` supervises 6 `m4-flush` workers
- Each waits in `vfork` for a child that sleeps in `ppoll` and never execs or exits
- State `D`, idle CPU

> On a real server the usual cause is block I/O or NFS; here it is a vfork wait.

### 4. D versus S

- `S` wakes on any signal it can act on
- A killable D sleep wakes only on a fatal signal
- An I/O-bound D task may not wake even for `kill -9`

> SIGTERM is caught here, so it does nothing.

### 5. The fix

- Stop the supervisor first
- Then `SIGKILL` the workers
- Load falls gradually

> Killing workers first only triggers a respawn.

### 6. Takeaway

- Look at state before CPU
- `wchan` says where it sleeps
- Find who restarts it

> Ask what they would do if the D state could not be killed.

## M5: Scheduler and cgroups

### 1. Sharing a CPU

- The scheduler (CFS/EEVDF) shares by weight
- Weights apply between cgroups first
- A share matters only under contention

> A lone job gets the whole CPU whatever its weight.

### 2. Seeing who is there

- `top -1`, `pidstat -u 1`, `taskset -p`
- `/proc/<pid>/cgroup`
- `cpu.weight`, `cpu.max`, `cpu.stat`

> Start from the slow service and ask who shares its CPU.

### 3. The fault

- `m5-batch` weight 10000, `m5-api` weight 100, same CPU
- The api gets about 1% under contention
- p99 stretch (request time / CPU time) in the hundreds

> Stretch 1.0 means no waiting beyond ordinary scheduling delay of up to 5 ms.

### 4. Protecting the api

- Lower `batch/cpu.weight` to 1, 5 or 10
- Or move batch to another CPU
- Batch keeps running and keeps getting CPU

> Equal weights: stretch about 5 on kernel 7.3, 8 CPUs; about 1 on 6.8, 4 CPUs. Measure.

### 5. Caps and idle

- `cpu.max` limits how much, not who goes first: unreliable here
- `nice` and `SCHED_IDLE` (`chrt -i`) rank tasks inside one cgroup: `chrt -i` fails here
- The group is scheduled before the tasks in it

> A per-task policy does not change the group's weight against its sibling.

### 6. Takeaway

- Weights for priority, quotas for limits
- Wait for the latency window to refresh
- Do not kill someone's work

> The stats window is about 10 s.

## M6: Syscall tracing

### 1. Syscalls

- Every file, lock and sleep crosses into the kernel
- Arguments, return value, errno
- Silent programs still make syscalls

> The kernel boundary does not depend on the program logging.

### 2. Reading strace

- `-f` threads, `-tt` timestamps, `-T` time in call
- `-e trace=`, `-c` summary
- `/proc/<pid>/task/*/wchan` and `syscall`

> ptrace stops the process on each call: not for a production hot path.

### 3. Fault one

- `m6-report` retries a missing config every 200 ms
- `openat` returns `ENOENT`
- It logs nothing

> arm64 has no `open` syscall.

### 4. Fault two

- `m6-worker`: two threads meet, then take two mutexes in opposite order
- Both threads sleep in `futex`
- No heartbeat

> Main is in `futex` too, waiting in `pthread_join`.

### 5. Fix or diagnose

- Create the config file with `output=`
- The deadlock needs a code change: diagnose only
- A single lock order prevents it

> Ask what a restart would do: it deadlocks again.

### 6. Takeaway

- Repeating errors point to missing things
- Everything asleep in futex points to locks
- Attach late, detach early

> Contrast a busy loop with a blocked process.

## M7: perf and flame graphs

### 1. Sampling

- `perf record` samples stacks
- Sampling is cheaper than tracing
- No PMU in VMs: use `cpu-clock`

> Samples are statistics, not a log.

### 2. Reading the output

- Self versus children
- Flame graph: width is samples, not time order
- Frame pointers make `-g` work

> An inlined function's time is counted in its caller.

### 3. The fault

- `m7-index` calls `strlen` in the loop condition of `normalize_key`
- `strlen` is inlined, so `normalize_key` owns the self time; 4096-byte key: O(n²)
- The write into the key stops the compiler hoisting it

> The other functions are O(n) so the profile has more than one bar.

### 4. Diagnosis path

- `perf top`, then `perf record -g`
- `perf report --stdio --no-children`
- `stackcollapse-perf.pl`, `flamegraph.pl`

> Record to `/root/results/m7.perf.data` once, before the fix; later recordings need another name.

### 5. The fix

- Compute `strlen` once
- Rebuild and restart
- Same `checksum`, far lower `ns_per_op`

> Design speedup is at least 100 times; the check asks for 10.

### 6. Takeaway

- Measure, change, measure
- Keep the output identical
- Ratios travel between machines; nanoseconds do not

> Why the check compares two binaries on one CPU.

## M8: Incident, the server is slow

### 1. The ticket

- API slow, deploys hang on stop, process table growing
- No cause given
- SLO: at least 90% good samples over 5 minutes

> Run it like a real incident: one person types, one keeps notes.

### 2. Triage method

- USE: utilisation, saturation, errors
- Then per process
- One symptom, one hypothesis, one test

> Debrief only from here.

### 3. Three faults

- Zombie leak (M2)
- SIGTERM ignored by the launcher (M3)
- Batch cgroup starving the api (M5)

> They are independent: fixing one does not clear another.

### 4. Fix without collateral

- Keep the job service and the batch job running
- Restart only what you changed
- Verify each fix before the next

> Ask which check would have caught a shortcut.

### 5. Holding the SLO

- `cat /run/m8/slo`
- Bad samples age out after 300 s
- A good sample: all three symptoms gone and the services running
- Latency condition: stats fresh, and each second the api waited for a CPU at most 2 times as long as it ran (fixed in the monitor)
- `/run/m8/slo.why` shows why a sample was bad: `stale`, `wait`, `zombie`, `term`, `down:<name>`, `stopped:<name>`, `dup:m5-api`
- `t3-p99` gates the neighbour fix; `t4-slo` checks that it holds
- p99 (task 3) is what users feel, but it moves with the host, so the SLO counts the waiting

> A green command is not a met SLO. Measured in CI: unfixed neighbour, good_pct 0 and wait / run 78.9 or more; weight 1 or batch moved, good_pct 92.7 to 93.0 and wait / run 0.26 or less. Weights 10 and 100 can pass the SLO on some machines and still fail `t3-p99`.

### 6. The incident report

- Cause, fix, how detected
- One phrase per cause
- Evidence over story

> Blameless: describe the mechanism.

## Wrap-up

### 1. The toolbox

- `ps`, `/proc`, `strace`, `perf`
- `pidstat`, `mpstat`, `taskset`
- cgroup files

> Ask each learner which tool they would open first, and why.

### 2. Method

- Symptom, evidence, mechanism, fix, proof
- No collateral damage
- Write it down

> Tie back to the M8 report.
