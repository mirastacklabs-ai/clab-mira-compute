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

# M1 teacher notes

## Learning goals

- Read PID, PPID and command name from `ps`, `pstree` and `/proc/<pid>/status`.
- Say what `fork` copies and what `exec` replaces.
- Say why PID 1 matters: it adopts orphans and has to collect them.
- Say how a parent learns, through `wait`, whether a child exited or was killed.

## Concepts by task

- t1: the process tree, `comm`, `PPid`, PID 1 (`tini`) in a container. The leaf gets its name from `exec`. `m1-root` and
  `m1-worker` rename themselves after `fork` with `prctl(PR_SET_NAME)`, which changes `comm` but not `cmdline`, so for a
  worker `/proc/<pid>/comm` and `/proc/<pid>/cmdline` differ.
- t2: signals end a process; the parent's `waitpid` gets the signal number; a supervisor restarts its child with a
  new PID.

## Checks

`show` reads `ps`, `pstree` and `/proc`. It cannot read `/run/m1/reaped.log`: the learner runs that (see
`## Learner runs`). Never guess what the log holds. Board signals (`query_metrics`, only with telemetry on):
`rate(mira_host_forks_total[1m])` and `mira_host_procs_running`. Both cover the whole VM, not one node.

### t1-tree

Compares the saved `m1-root` and `m1-worker` lines with the live PID and PPID, and needs two `m1-leaf` lines whose
PPID is a live worker. Leaf PIDs are not compared, because t2 replaces one. Measured on arm64: `tree_ok=0` before,
`tree_ok=1` after.

**Proves:** the learner read the live parent and child relations and saved them.

**Evidence:** `show`: `ps -eo pid=,ppid=,comm=` or `pstree -p`; `cat /proc/<pid>/comm` and `cat /proc/<pid>/cmdline` for
a worker.

**Ask:** "Pick one `m1-leaf`. Who is its parent, and who is that process's parent?"

**Misconceptions:** A new process always shows a new name (a forked child keeps the parent's until it execs or renames
itself). `comm` and `cmdline` are the same thing. `docker top` PIDs are the node's PIDs.

**Ladder:**

1. Look with `show`: `pstree -p`, then `ps -eo pid=,ppid=,comm=`.
2. Nothing for the learner to paste: `show` reads all of it.
3. Nudge: "Which column tells you who started a process?"
4. Hint 1 (`next_hint`): list every process with its parent and pick out the `m1-` ones.
5. Hint 2: the columns to copy and the file format in the task sheet.
6. Last step before the answer: the learner has the five `m1-` rows on screen and only has to write them in the
   `pid= ppid= comm=` format.
7. "Just tell me": core's rule 6.

### t1-init

Needs `init_comm=tini` in the tree file. Measured: `init_ok=0` before, `init_ok=1` after.

This is a constant observation check (PID 1 is always the same), an accepted exception to the live-evidence rule: a
hand-written line passes it. Do not state the value to the learner.

**Proves:** the learner looked up what runs as PID 1.

**Evidence:** `show`: `cat /proc/1/comm`.

**Ask:** "If a worker died, who would adopt its leaf?"

**Misconceptions:** PID 1 in a container is `systemd`, or is the first `m1-` process. PID 1 is only special at boot.

**Ladder:**

1. Look with `show`: `pstree -p` (read its root).
2. Nothing for the learner to paste.
3. Nudge: "Which number is at the top of the tree, and where does the kernel keep that process's name?"
4. Hint 1: PID 1 and `/proc/1/comm`.
5. Hint 2: the `init_comm=` line in the tree file.
6. Last step before the answer: the learner has read `/proc/1/comm` and only has to add the line.
7. "Just tell me": core's rule 6.

### t2-reap

Needs `pid`, `signal=15` and `reaper` to match one line of `/run/m1/reaped.log`. Measured: `reap_ok=0` before,
`reap_ok=1` after.

**Proves:** the parent learnt through `waitpid` which signal ended its child.

**Evidence:** learner runs `cat /run/m1/reaped.log`; `show`: `ps -eo pid=,ppid=,comm=` before and after.

**Ask:** "When the leaf dies, which process is told, and how would you know its PID before you send the signal?"

**Misconceptions:** The leaf logs its own death. `reaper` is PID 1 or `m1-root`. A leaf's PID can still be looked up
after the kill. A replacement leaf reuses the old PID.

**Ladder:**

1. Look with `show`: `ps -eo pid=,ppid=,comm=` for the current leaves and their parents. Look again after the kill.
2. Ask the learner to run `cat /run/m1/reaped.log` and paste the output.
3. Nudge: "What changed in the list, and what did the program write down about it?"
4. Hint 1: note a leaf's PPID, `kill -TERM` it, read the log.
5. Hint 2: the log line for that leaf holds what the answer file asks for.
6. Last step before the answer: the learner has the log line and only has to copy its fields into
   `/root/results/m1-reap.txt`.
7. "Just tell me": core's rule 6.

## Learner runs

`show` cannot read this. Ask for the exact command and the pasted output:

- `cat /run/m1/reaped.log`

The learner also sends the signal (`kill -TERM <pid>`) and writes the answer files.

## Sim pitfalls

- PIDs belong to the container's PID namespace; `docker top` on the host shows other numbers.
- A restart of the lab changes every PID, so saved files become stale.
- Killing a worker instead of a leaf orphans its leaf to `tini`, and no new leaf replaces it. Run
  `mira lab reset` to start again.

## If stuck

- Ask the learner to name the parent of one leaf, then the parent of that parent.
- For t2, ask who is told when a child dies, and where this program writes it down.
- A killed leaf's PID is gone from `ps` at once; it has to be noted before the `kill`, or read from the log.
