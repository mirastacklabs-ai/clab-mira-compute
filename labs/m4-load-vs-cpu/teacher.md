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
7. **VM:** `mira vm up` and `mira vm down`; never advise `colima`, which can break other labs.
8. **Claim only what a tool call ran and returned:** the learner acts on it.
<!-- session-rules:end -->

# M4 teacher notes

## Learning goals

- Say that the load average counts runnable and uninterruptible tasks, and is not a CPU percentage.
- Find `D` tasks with `ps`, `/proc/<pid>/stat` and `/proc/<pid>/wchan`.
- Tell an I/O-style load from a CPU load with `mpstat` and `pidstat`.
- Say which signals can end a killable wait, and why some `D` waits cannot be ended at all.

## Concepts by task

- t1: load average, 1/5/15 minute averages, states `R`, `S` and `D`, `wchan`, VM-wide load versus container `ps`.
- t2: pending signals, killable sleep (`TASK_KILLABLE`), supervisors that restart workers.

Each worker calls `vfork`, and the child sleeps without ever calling `exec` or `_exit`. The parent waits in the
kernel (`wchan` `kernel_clone` on arm64) in a killable, uninterruptible sleep. The children are in state `S` and
are also named `m4-flush`.

## Checks

Measured on arm64 (colima-mira), 5 broken and 5 fixed runs. The checks count tasks in this container and never
read the load average.

### t1-cause

Needs `state=D`, a `meaning` containing `uninterruptible`, `parent=m4-flusher` and, as `pid`, a worker PID that
`/var/log/m4-flusher.log` lists as started. A copied answer file without a real PID fails. Measured: `cause_ok=0`
before (5 of 5, also with a filled-in file that has no PID or a wrong one), `cause_ok=1` after (5 of 5).

**Proves:** the learner tied the load to tasks in uninterruptible sleep and to their parent, on this run.

**Evidence:** `show`: `uptime`, `cat /proc/loadavg`, `mpstat 1 3`, `pidstat 1 3`, `vmstat 1 3`,
`cat /proc/pressure/cpu`, `ps -eo pid,ppid,stat,wchan:32,comm`, `cat /proc/<pid>/wchan`. Board: `mira_host_load1`
against idle CPU, `mira_host_procs_running`, `mira_host_procs_blocked`, CPU pressure (all VM-wide). `procs_blocked`
counts I/O waits, and may read 0 for this `vfork`
wait: say so, that is the lesson.

**Ask:** "The CPUs are mostly idle. What else can the load number be counting?"

**Misconceptions:** Load is CPU percent. High load means a CPU hog. All sleeping tasks count. `ps` shows the whole VM.
`procs_blocked` shows every `D` task.

**Ladder:**

1. Look with `show`: `cat /proc/loadavg`, `mpstat 1 3`, then `ps -eo pid,ppid,stat,wchan:32,comm`.
2. Nothing for the learner to paste: `show` reads all of it.
3. Nudge: "Sort the rows by the STAT column in your head: which letter is not about running or ordinary sleep?"
4. Hint 1 (`next_hint`): which process state counts toward load but uses no CPU.
5. Hint 2: the `ps` columns: the shared state letter, then `wchan` and PPID.
6. Last step before the answer: the learner has the stuck rows and the parent's PID, and only has to read the parent's
   name and write `/root/results/m4-cause.txt`.
7. "Just tell me": core's rule 6.

### t2-dstate

The highest number of `D` tasks in 3 samples, 1 s apart. Measured: `dstate_max=6` before (5 of 5),
`dstate_max=0` after (5 of 5).

**Proves:** no task is left in uninterruptible sleep.

**Evidence:** `show`: `ps -eo pid,ppid,stat,wchan:32,comm` after each signal; `cat /proc/<pid>/status`, where `ShdPnd`
shows `0000000000004000` after a `SIGTERM` (pending). Board: `mira_host_load1` falls slowly (VM-wide).

**Ask:** "You sent `SIGTERM` and nothing changed. Is the signal lost, or waiting?"

**Misconceptions:** `D` tasks ignore every signal (this wait is killable, some disk or NFS waits are not). `kill -9`
once is enough (the workers come back). Load drops at once after the fix.

**Ladder:**

1. Look with `show`: `ps -eo pid,ppid,stat,wchan:32,comm`, again a few seconds after the learner's kill.
2. Nothing for the learner to paste. They send the signals.
3. Nudge: "A few seconds after you killed one, how many are in `D`, and are the PIDs the same?"
4. Hint 1 (`next_hint`): only a fatal signal ends a killable sleep, and something restarts the workers.
5. Hint 2: the workers' PPID, and what can still start a new one while they are being removed.
6. Last step before the answer: the learner knows the parent's PID and which signal works, and has to decide the order
   and run the commands.
7. "Just tell me": core's rule 6.

### t2-supervisor

The number of `m4-flusher` processes. Measured: `supervisor=1` before (5 of 5), `supervisor=0` after (5 of 5).

**Proves:** the process that restarts the workers is gone.

**Evidence:** `show`: `ps -eo pid,ppid,stat,comm`.

**Ask:** "Who started the replacement worker?"

**Misconceptions:** Killing all workers is enough. `tini` restarts them. The parent of a stuck worker is another
`m4-flush`.

**Ladder:**

1. Look with `show`: `ps -eo pid,ppid,stat,comm`.
2. Nothing for the learner to paste.
3. Nudge: "Compare a new worker's PPID with the old one's. What do you see?"
4. Hint 1 (`next_hint`): the workers come back because their parent restarts them.
5. Hint 2: `ps -o ppid= -p <pid>` leads to the process that starts them.
6. Last step before the answer: the learner has found the parent by PID and only has to end it, in the right order.
7. "Just tell me": core's rule 6.

## Learner runs

Nothing: `show` reads every piece of evidence in this lab. The learner sends the signals and writes the answer file.

## Sim pitfalls

- The load average rises over a minute or two after the start. Right after a start it can still be low.
- It also includes other labs on the same VM, so the number is rarely exactly 6.
- `pgrep -x m4-flush` lists the sleeping children too (state `S`). Count states, not names.
- Each killed and replaced worker leaves one orphaned child behind until the last `pkill`.

## If stuck

- Ask what `mpstat` says about idle CPU, then what else could be counted in the load.
- Ask the learner to sort `ps` output by the STAT column.
- For t2, ask what happened to the number of workers a few seconds after the kill, and who started the new one.
