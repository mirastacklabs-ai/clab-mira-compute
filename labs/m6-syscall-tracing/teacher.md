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

# M6 teacher notes

## Learning goals

- Attach `strace` to a running process and read a line: syscall, arguments, return value, `errno`, time.
- Use `-f` to see every thread, `-e trace=` to filter and `-c` to summarise.
- Find a silently retried failure, and a deadlock, without source code or logs.
- Read `/proc/<pid>/task/*/wchan` and `syscall`, and say what `strace` costs.

## Concepts by task

- t1: syscalls, `errno`, retry loops that log nothing, `openat` (arm64 has no `open`).
- t2: threads, mutexes, `futex` wait, lock order, why a deadlock uses no CPU and never ends.

## Checks

### t1-diag

**Proves:** the learner saw, from outside, which call the silent program repeats, on which path and with which error.

**Evidence:** Learner runs `strace`. With `show`: `ps -eo pid,stat,wchan:32,comm` (alive, sleeping) and `cat
/proc/<pid>/status` (`voluntary_ctxt_switches` grows when read twice: it wakes and sleeps again). The board's
context switches are VM-wide and don't single out the process; container CPU is near 0. No board shows syscalls.

**Ask:** "The log is empty and the process is alive. What can you still watch it do from outside?"

**Misconceptions:** "No log means it does nothing." Naming the sleep call as the blocker: it is only the retry pause.
Reading `= -1` as the errno itself.

**Ladder:**

1. Look with `show`: its state in `ps` and the context switch counts in its `status`.
2. Ask them to run `strace -tt -p <pid>` for a few seconds, stop it with Ctrl-C and paste a few lines.
3. Nudge: "Which line comes back again and again, and what did the kernel answer?"
4. Hint 1 (`next_hint` for `t1-diag`).
5. Hint 2.
6. Last step before the answer: they have the repeating line; ask them to name its three parts in turn (the
   call, the path, the name after `= -1`) and to write the file.
7. For "just tell me": core's rule 6.

**Details:**

Needs `blocking_syscall` `open` or `openat`, `errno=ENOENT` and `path=/etc/m6/report.conf`. Measured on arm64 (CI
adds amd64): `diag_ok=0` in 5 broken runs, `diag_ok=1` in 5 fixed runs.

### t1-report

**Proves:** the cause was removed and the running program now writes its report again and again.

**Evidence:** `show` `cat /root/results/m6-report.txt` twice, a few seconds apart (`generated=` advances), and `ps -eo
pid,stat,comm`. The config file is under `/etc`, so the learner reads it.

**Ask:** "The program retries on its own. What would it need to find the next time it tries?"

**Misconceptions:** "I must restart it" (it retries every 200 ms). Writing the report file by hand: the check needs
`generated=` to advance. A config line without `output=`.

**Ladder:**

1. Look with `show`: the report file (it may not exist yet) and the process in `ps`.
2. Ask them to run `ls -l /etc/m6/` and `cat /etc/m6/report.conf` and to paste the output, errors included.
3. Nudge: "Compare the path in your trace with what is on disk. What does the task say the file holds?"
4. Hint 1 (`next_hint` for `t1-report`).
5. Hint 2.
6. Last step before the answer: the directory and the file both have to exist; ask them to create them, with
   the line from Task 1, then read the report twice.
7. For "just tell me": core's rule 6.

**Details:**

Age in seconds of the report's `generated=` time, limit 10. The value is `NA` unless the config file exists,
`m6-report` is running and `generated=` advances within 6 s, so a hand-written report does not pass and a stopped
program gives `NA`. Measured on arm64 (CI adds amd64): `NA` in 5 broken runs, 0 to 1 in 5 fixed runs; `NA` for a
hand-written report, and for a stopped or killed program.

### t2-diag

**Proves:** the learner showed what every thread waits in and why none of them can be woken.

**Evidence:** `show` `ps -L -o tid,stat,wchan:32,comm -p <pid>` (every thread, its state and wait function), `cat
/proc/<pid>/status` (`Threads`) and `cat /proc/<pid>/stack` (main thread only). `strace -f` and the per-thread `syscall`
files are the learner's. Board: container CPU near 0.

**Ask:** "How many threads does it have, what is each one waiting for, and who would have to wake it?"

**Misconceptions:** "It is busy looping" (it uses no CPU). "`strace -p` shows the whole program" (without `-f`, one
thread). "A timeout will end it" (these waits have none). `cause=waiting on a lock` names the symptom, not the
mechanism, and does not pass.

**Ladder:**

1. Look with `show`: `ps -L` for the threads and their `wchan`, and `Threads` in `status`.
2. Ask them to run `strace -f -tt -p <pid>`, or
   `for t in /proc/<pid>/task/*; do echo "$t $(cat $t/wchan) $(cat $t/syscall)"; done`, and to paste it.
3. Nudge: "One argument differs between some of the threads. What is it, and what does it stand for?"
4. Hint 1 (`next_hint` for `t2-diag`).
5. Hint 2.
6. Last step before the answer: ask what each of the two locking threads already holds while it waits, and what
   the main thread waits for; let them name the pattern and write the three lines.
7. For "just tell me": core's rule 6.

**Details:**

Needs `blocking_syscall=futex`, `threads_blocked` of 2 or 3 (two deadlocked threads, plus `main` in `pthread_join`)
and a `cause` containing `deadlock`, `lock order` or `lock-order`. Measured on arm64 (CI adds amd64): `worker_ok=0`
in 5 broken runs, `worker_ok=1` in 5 fixed runs.

## Learner runs

`show` cannot read these. Ask the learner to run the exact command on the node and paste the output. Never guess
what it holds, and never say you ran it.

| Command | Gives |
|---|---|
| `strace -tt -p <pid>` and `strace -f -tt -p <pid>` | the syscalls, arguments, `errno`; with `-f`, every thread |
| `for t in /proc/<pid>/task/*; do echo "$t $(cat $t/wchan) $(cat $t/syscall)"; done` | each thread's wait and call |
| `ls -l /etc/m6/` and `cat /etc/m6/report.conf` | whether the config exists, and what it holds |

`strace` stays the learner's tool. Ask for a few lines and Ctrl-C: a second tracer on the same process fails.

## Sim pitfalls

- Only one tracer per process: a second `strace -p` fails with "Operation not permitted" until the first stops.
- `strace -p` without `-f` on the worker shows only the main thread, waiting on the others.
- The first field of `/proc/<pid>/task/*/syscall` is a number that differs by architecture (`futex` is 98 on arm64,
  202 on amd64). The name of the `wchan` function differs between kernel versions.
- A typo in the config line leaves the program retrying: `strace` then shows the config being read every 200 ms.
- The slow-connect case (waiting on the network) is not part of this lab.

## If stuck

- t1: ask what the program does between two identical lines, and what `= -1` means.
- t2: ask how many threads the process has, then what each one waits for. Compare the futex addresses.
- Ask who could wake a thread that waits for a lock, and what that thread is doing now.
