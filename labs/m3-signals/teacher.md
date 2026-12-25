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

# M3 teacher notes

## Learning goals

- Name the three dispositions of a signal: default, ignore, handler.
- Read and decode `SigIgn`, `SigCgt` and `SigBlk` in `/proc/<pid>/status`.
- Say what `fork` and `exec` keep: ignored signals stay ignored, caught signals go back to default.
- Say what a graceful `SIGTERM` shutdown does, and what `SIGKILL` loses.

## Concepts by task

- t1: bit masks (bit n-1 is signal n), `trap ''` in a launcher, inheritance across `exec`, the K&R idiom that keeps
  an inherited ignore.
- t2: a running process keeps its dispositions, so the service has to be restarted from a fixed launcher; drain,
  exit status, `SIGTERM` then `SIGKILL`.

## Checks

Measured on arm64 (colima-mira), 5 runs broken and 5 fixed for the service checks.

`show` reads `ps` and `/proc`. It cannot read `/run/m3` or the launcher: see `## Learner runs`. Board numbers from
`query_metrics` need telemetry on.

### t1-diag

Needs `ignored=` containing `SIGTERM`, `TERM` or `15`, `culprit=` containing `m3-run`, and `sigign=` equal to the
`SigIgn` mask of the running `m3-svc` or of the one started at deploy (saved in `/run/m3/boot-sigign`), so a file
written without reading `/proc` fails. Measured: `diag_ok=0` before, `diag_ok=1` after. The broken mask is
`0000000000004001` (`SIGHUP` and `SIGTERM`).

**Proves:** the learner read the live mask, named the signal and traced it to the file that set it.

**Evidence:** `show`: `ps -eo pid,ppid,comm` for the PID, then `cat /proc/<pid>/status` (`SigIgn`, `SigCgt`). The
launcher: learner runs it.

**Ask:** "The mask is hexadecimal. Which bit would stand for `SIGTERM`, and in which of the masks do you find it?"

**Misconceptions:** Bit 15 is signal 15 (signal n is bit n-1). `SigCgt` and `SigIgn` mean the same. The service's own
code is the culprit. `SIGKILL` can be ignored. `exec` resets ignored signals too.

**Ladder:**

1. Look with `show`: `ps -eo pid,ppid,comm`, then `cat /proc/<pid>/status` of `m3-svc`.
2. Once the learner has followed `m3-ctl`, ask them to run `cat /usr/local/bin/m3-ctl`, then the launcher it names, and
   paste them. Do not read the launcher's content out before they get there.
3. Nudge: "Who started `m3-svc`, and what could have been set before it began?"
4. Hint 1 (`next_hint`): the signal masks and which bit is set in `SigIgn`.
5. Hint 2: turn each bit into a signal number with `kill -l`, and see how `m3-ctl` launches the service.
6. Last step before the answer: the learner has the decoded signals and the launcher open, and only has to name the
   line's effect and write the three keys.
7. "Just tell me": core's rule 6.

### t2-sigign

Bit 14 of `SigIgn` of the oldest running `m3-svc`. Measured: `term_ignored=1` broken, `term_ignored=0` fixed.
With the service stopped the value is `NA` and the check fails.

**Proves:** the running service was restarted with `SIGTERM` no longer ignored.

**Evidence:** `show`: `cat /proc/<pid>/status` of the running `m3-svc`, before and after. Board: container CPU and
`rate(mira_host_forks_total[1m])` (VM-wide) move on a restart; no board shows masks.

**Ask:** "You changed a file. Why would a process that is already running notice?"

**Misconceptions:** Editing the launcher changes the running process. The service can un-ignore a signal it left
ignored. Keeping `SIGHUP` ignored is wrong (it is fine).

**Ladder:**

1. Look with `show`: `cat /proc/<pid>/status` of `m3-svc`.
2. If the PID or the state is unclear, ask for `cat /run/m3/pid`. Ask them to paste the launcher after their edit.
3. Nudge: "Is this the same process you looked at before you changed anything?"
4. Hint 1 (`next_hint`): restart it from a launcher that does not ignore `TERM`.
5. Hint 2: the launcher that `m3-ctl` runs, what it does with signals before `exec`, and that a process keeps its
   dispositions.
6. Last step before the answer: the learner knows which line to change and that a restart is needed; they make the edit
   and restart.
7. "Just tell me": core's rule 6.

### t2-stop

Starts a second `m3-svc` with state in `/run/m3-probe` through `/usr/local/bin/m3-run`, sends it `SIGTERM` and times
the exit. It does not touch the learner's service. Measured: `stop_ms=99999` broken (no exit in 6 s), 1115 to 1142
fixed (1000 ms drain plus up to one 100 ms request). The bound is 5000.

**Proves:** a new service started by the launcher drains and exits cleanly on `SIGTERM`.

**Evidence:** Learner runs `time m3-ctl stop` and `cat /run/m3/clean`, then `m3-ctl start`. `run_checks` gives
`stop_ms`.

**Ask:** "What does a stop tool do when `SIGTERM` gets no answer, and what is lost then?"

**Misconceptions:** A stop that returns means a clean stop (the forced kill also returns). A fast exit is enough without
`clean_exit=1`. The check stops the learner's own service (it starts its own copy).

**Ladder:**

1. Look with `show`: `ps -eo pid,ppid,comm` to see whether `m3-svc` runs.
2. Ask the learner to run `time m3-ctl stop`, then `cat /run/m3/clean`, then `m3-ctl start`, and paste the output.
3. Nudge: "Did the service get to finish its work, or was it killed? How can you tell?"
4. Hint 1 (`next_hint`): the check starts its own copy through the launcher and sends `SIGTERM`.
5. Hint 2: the launcher decides what a new service ignores; time a stop on a new instance.
6. Last step before the answer: the learner sees the stop is still forced and knows the launcher is where to look; they
   correct it and start a new instance.
7. "Just tell me": core's rule 6.

## Learner runs

`show` cannot read these. Ask for the exact command and the pasted output:

- `cat /run/m3/pid /run/m3/clean`
- `cat /usr/local/bin/m3-ctl`
- `cat /usr/local/bin/m3-run` (the culprit, so hidden from the tutor by design; ask only once the learner is tracing how
  the service is launched)

The learner also runs `time m3-ctl stop` and `m3-ctl start`, edits the launcher and writes the diagnosis.

## Sim pitfalls

- The first `m3-ctl restart` after the fix still takes 5 s: the old process still ignores `SIGTERM`.
- Editing `m3-run` without a restart passes `t2-stop` but not `t2-sigign`.
- `SigIgn` also shows bit 0 (`SIGHUP`). Keeping `trap '' HUP` is fine.
- The check needs the service running; after testing `m3-ctl stop`, the learner has to run `m3-ctl start`.
- Extra instances started by hand confuse the checks: run `pgrep -a -x m3-svc` and kill any extra instances.
- `mira lab reset` restores the fault.

## If stuck

- Ask which of default, ignore and handler the service has for `SIGTERM`, and which mask would show each.
- Ask who started `m3-svc`. `ps` shows `tini` as its parent, so point to `m3-ctl` and read what it runs.
- Show the difference between `SigIgn` and `SigCgt` before and after the fix.
