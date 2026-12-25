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

# M2 teacher notes

## Learning goals

- Say what a zombie is: an exited child whose status its parent has not collected.
- Say why a zombie cannot be killed, and what removes it.
- Fix a parent with `waitpid` or by ignoring `SIGCHLD`, and say what each one gives up.
- Say what happens to orphans and why PID 1 must reap.

## Concepts by task

- t1: state `Z` and `<defunct>`, PPID, `/proc/<pid>/status`, a child without `exec` keeps the parent's name.
- t2: `SIGCHLD`, `SIG_IGN` and `SA_NOCLDWAIT`, `waitpid` with `WNOHANG`, adoption by PID 1.

## Checks

`show` reads `ps` and `/proc`. It cannot read the source or `/run/m2`: see `## Learner runs`. Board numbers from
`query_metrics` need telemetry on. Fork rate is VM-wide; container CPU is per container.

### t1-parent

Needs `parent_comm=m2-spawner`, a `parent_pid` that `/run/m2/pids.log` lists, and `zombie_pid`. While that parent
runs, `zombie_pid` must be a zombie whose PPid is the parent. Once it is gone, `zombie_pid` only has to be higher
than `parent_pid`, so a file saved before the fix still passes. Measured: on arm64, `parent_ok=0` with no file, `parent_ok=0` with a made-up `zombie_pid`
while the parent runs (5 runs), `parent_ok=1` with the real answer after the fix (5 runs).

**Proves:** the learner traced the zombies to the live process that should collect them.

**Evidence:** `show`: `ps -eo pid,ppid,stat,comm`; `cat /proc/<pid>/status` and `cat /proc/<pid>/comm`.

**Ask:** "A zombie runs no code. So whose job is it to make it disappear?"

**Misconceptions:** The zombie itself is the problem process. `kill -9` should work on it. Zombies hold memory. A
zombie's PID is the parent's PID, because both show the same name.

**Ladder:**

1. Look with `show`: `ps -eo pid,ppid,stat,comm`.
2. Nothing for the learner to paste: `show` reads all of it.
3. Nudge: "What do the dead rows have in common, apart from the state?"
4. Hint 1 (`next_hint`): state `Z` and the PPID column.
5. Hint 2: the `ps` listing of the zombies and of their parent, and the four keys of the answer file.
6. Last step before the answer: the learner has a zombie's PID and PPID on screen and only has to read the parent's name
   and write `/root/results/m2-parent.txt`.
7. "Just tell me": core's rule 6.

### t2-zombies

The highest number of zombies that are at least 2 s old, over 3 samples 1 s apart. `etimes` counts whole seconds since the child started. The age limit lets a
`waitpid` loop pass, although it leaves each job a zombie for up to 500 ms. A freshly restarted unfixed service
still fails: its first zombie is 2 s old by the third sample. Measured: on arm64, unfixed `zombies_max=40` at the cap (5 runs) and `zombies_max=1` right after a restart
(5 runs); fixed with `SIG_IGN`, `zombies_max=0` (5 runs).

**Proves:** finished jobs no longer stay in the process table.

**Evidence:** `show`: `ps -eo pid,ppid,stat,comm`, repeated a few seconds apart. Board:
`rate(mira_host_forks_total[1m])` shows job churn (VM-wide); no board counts zombies. The learner pastes the source.

**Ask:** "When a child exits, what does the kernel send the parent, and what does this parent do then?"

**Misconceptions:** `kill` or a PID 1 cleanup is the fix. Editing the source is enough without a rebuild and restart.
One `waitpid` before the loop collects later children. The default `SIGCHLD` action and `SIG_IGN` are the same.

**Ladder:**

1. Look with `show`: `ps -eo pid,ppid,stat,comm`, twice, a few seconds apart.
2. Ask the learner to run `cat /root/m2-zombies-src/m2-spawner.c` and paste it. Never guess what their copy holds.
3. Nudge: "Which call would make the kernel forget a dead child, and where in this program would it have to run?"
4. Hint 1 (`next_hint`): a parent must call `wait`, or exit so PID 1 adopts and reaps.
5. Hint 2: where to look in the source: what runs once and what runs on every pass, plus the Background on `SIGCHLD`.
6. Last step before the answer: the learner names one of the two ways (tell the kernel about `SIGCHLD`, or collect in
   the loop) and the place for it; they still write the line, rebuild and restart.
7. "Just tell me": core's rule 6.

### t2-running

The increase of `jobs=` in 2 s, so that stopping the service does not count as a fix. `NA` when no `m2-spawner`
runs. Measured: on arm64, unfixed `jobs_delta=4` right after a restart (5 runs) and 0 at the cap (5 runs); fixed,
`jobs_delta=4` (5 runs).

**Proves:** the leak was fixed without stopping the service.

**Evidence:** `show`: `ps -eo pid,ppid,stat,comm` for one `m2-spawner` not in state `Z`. Learner runs `cat /run/m2/jobs`
twice, a few seconds apart.

**Ask:** "How would you show that the service is still doing work, not only that the zombies are gone?"

**Misconceptions:** No zombies means fixed. A running process means it is doing jobs (at the cap it starts none). A
failed build replaces the program.

**Ladder:**

1. Look with `show`: `ps -eo pid,ppid,stat,comm`. Is there a live `m2-spawner`?
2. Ask the learner to run `cat /run/m2/jobs`, wait a few seconds, run it again and paste both.
3. Nudge: "What should that counter do if the service is healthy?"
4. Hint 1 (`next_hint`): the service must keep running jobs.
5. Hint 2: `m2-ctl`, a failed build leaving the old program, and the `jobs=` counter.
6. Last step before the answer: the learner sees the counter is flat or the process is missing, and only has to check
   the build output and start or restart with `m2-ctl`.
7. "Just tell me": core's rule 6.

## Learner runs

`show` cannot read these. Ask for the exact command and the pasted output:

- `cat /root/m2-zombies-src/m2-spawner.c` (the fix site, so hidden from the tutor by design)
- `cat /run/m2/jobs`

The learner also edits the source, rebuilds with `make -C /root/m2-zombies-src install`, restarts with `m2-ctl restart`
and writes the answer file.

## Sim pitfalls

- About 20 s after start the unfixed service reaches 40 zombies and starts no more jobs, so `t2-running` fails too.
  That is the safety cap, not a second fault.
- `signal(SIGCHLD, SIG_IGN)` changes nothing until the source is rebuilt and the service restarted.
- A `waitpid` loop placed at the `TODO: setup` line, before the `for` loop, runs once and collects nothing.
- PIDs belong to the container's PID namespace; `docker top` on the host shows other numbers.

## If stuck

- Ask who the parent of one zombie is, and what that parent is doing.
- Ask what information the kernel is keeping for a dead child, and for whom.
- If the source is broken, copy it again: `cp /opt/lab/src/m2-spawner.c /root/m2-zombies-src/`.
