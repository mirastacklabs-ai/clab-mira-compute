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

# M7 teacher notes

## Learning goals

- Sample a running process with `perf record -g` and read `perf report`.
- Tell self time from children time.
- Read a flame graph: width is share of samples, not time order.
- Find an accidental O(n²) loop and prove the fix with a fixed benchmark.

## Concepts by task

- t1: sampling versus tracing, `cpu-clock` without a PMU, frame-pointer call graphs, symbols, flame graphs.
- t2: loop conditions that are recomputed, why the compiler keeps the call, before and after measurement, output
  equality as a guard against a "fix" that drops work.

## Checks

### t1-hot

**Proves:** the learner's answer agrees with their own recording: the function with the most self time.

**Evidence:** Learner runs `perf report`. With `show`: `top -b -n1` or `pidstat -u 1 3` (`m7-index` uses one CPU), `ls
-l /root/results` (the recording exists) and `cat /root/results/m7-hot.txt`. The board shows the container's CPU at
about one CPU, not the function.

**Ask:** "`top` says which process is hot. What would you need to see inside it?"

**Misconceptions:** Sorting by children and naming `main`. Answering `strlen` from reading the source: it is inlined, so
perf shows the caller. Recording without `-g`, or with `-e cycles` (no PMU).

**Ladder:**

1. Look with `show`: `pidstat -u 1 3`, then `ls -l /root/results`.
2. Ask them to run `perf report -i /root/results/m7.perf.data --stdio --no-children 2>/dev/null | head -40`
   (after the `perf record` of Task 1) and to paste the top rows.
3. Nudge: "Which column is the function's own time, and which includes what it calls?"
4. Hint 1 (`next_hint` for `t1-hot`).
5. Hint 2.
6. Last step before the answer: ask them to read the `Symbol` of the first row of the self-time report and to
   write it in the file.
7. For "just tell me": core's rule 6.

**Details:**

Needs `hot_function=normalize_key` in `/root/results/m7-hot.txt` (`hot_ok=1`), and the recording `/root/results/m7.perf.data`
must show that symbol with the most self time of `m7-index`. Writing the answer file alone fails. `self_pct` is not
checked. Measured on arm64: `NA` in 5 broken runs, `normalize_key` in 5 fixed runs (99.7% to 99.8% self time).

### t1-flame

**Proves:** a flame graph of that recording was drawn and saved.

**Evidence:** `show` `ls -l /root/results` (size of `m7-flame.svg` and of the recording). Do not `cat` the SVG or the
recording: they are large. The learner opens the SVG in a browser.

**Ask:** "In the graph, what does the width of a box mean? And what does left to right mean?"

**Misconceptions:** Left to right read as time order (it is alphabetical). "The tallest tower is the problem" (width
matters, not height).

**Ladder:**

1. Look with `show`: `ls -l /root/results`.
2. If the file is missing or small, ask them to run their pipeline again and to paste any error. The copy command
   to open it is in Task 1 of the README.
3. Nudge: "`perf report` reads the recording. Which command turns it into one stack per sample?"
4. Hint 1 (`next_hint` for `t1-flame`).
5. Hint 2.
6. Last step before the answer: the README's Task 1, step 3, is the pipeline; ask which of its three stages they
   have, and what the next one reads.
7. For "just tell me": core's rule 6.

**Details:**

`/root/results/m7-flame.svg` must be larger than 1024 bytes, start as SVG or XML, hold a `flamegraph.pl` box for
`normalize_key`, and agree with the recording as above. Measured: `flame_ok=0` in 5 broken runs, `flame_ok=1` in 5
fixed runs.

### t2-output

**Proves:** the faster program still does the same work.

**Evidence:** Learner runs `m7-index --bench 1` and `/usr/local/lib/mira/m7-index.orig --bench 1` and pastes both
`checksum=` lines. `show` and the board cannot see them.

**Ask:** "Your program is faster. How do you know it did not just do less?"

**Misconceptions:** "It passes before any change, so it means nothing": it guards the fix. Dropping the lowercasing or
shortening the key changes the checksum.

**Ladder:**

1. Look with `show`: that `m7-index` is running again after the restart (`ps -eo pid,etime,comm`).
2. Ask them to run both `--bench 1` commands and to paste the output.
3. Nudge: "Which line of the two outputs has to match exactly?"
4. Hint 1 (`next_hint` for `t2-output`).
5. Hint 2.
6. Last step before the answer: if the lines differ, ask what their edit changed besides the speed, and to
   compare with the original in `/opt/lab/src/m7-index.c`.
7. For "just tell me": core's rule 6.

**Details:**

The `checksum=` of the installed and the original binary must match. It covers the normalized keys and hashes of a
fixed set of 64 records, then changes each record and indexes it again, so a result cache keyed on the
record number fails. It passes in the broken state too (5 of 5 runs, and 5 of 5 fixed): it only guards the fix.

### t2-speedup

**Proves:** the installed indexer spends at most a tenth of the original CPU time per record.

**Evidence:** Learner runs both `--bench 1` commands (`ns_per_op`). With `show`: `ps -eo pid,etime,comm` (restarted
after the build) and `pidstat -u 1 3`, which shows the service at one CPU before and after: it loops without a pause, so
CPU percent says nothing about the speedup.

**Ask:** "For one key of 4096 bytes, how many times does the loop condition run, and what does each run cost?"

**Misconceptions:** "The compiler moves the call out by itself" (the loop writes into the key). "Higher optimisation
will do it." Editing without `make ... install`. Expecting `pidstat` to show a lower CPU after the fix.

**Ladder:**

1. Look with `show`: the process age, to see whether the new binary was started.
2. `show` cannot read the source. Ask them to paste the loop of the hot function, and after an edit the `ns_per_op`
   of both binaries.
3. Nudge: "Which part of the `for` line runs on every iteration?"
4. Hint 1 (`next_hint` for `t2-speedup`).
5. Hint 2.
6. Last step before the answer: ask where a value that does not change inside the loop could be computed, and let
   them write the edit.
7. For "just tell me": core's rule 6.

**Details:**

Original `ns_per_op` divided by installed `ns_per_op`, best of two one-second runs each, alternating, on the
service's CPU. `ns_per_op` is CPU time, so the running service does not distort it. Threshold `>= 10`. Measured on
arm64: 0.9 to 1.1 in 5 broken runs (about 4.2 ms per record), 494 to 513 in 5 fixed runs (about 8.5 us per record).

## Learner runs

`show` cannot read these. Ask the learner to run the exact command on the node and paste the output. Never guess
what it holds, and never say you ran it.

| Command | Gives |
|---|---|
| `perf record -e cpu-clock -F 499 -g -p <pid> -o /root/results/m7.perf.data -- sleep 10` | the recording |
| `perf report -i /root/results/m7.perf.data --stdio --no-children 2>/dev/null \| head -40` | self time per symbol |
| `m7-index --bench 1` and `/usr/local/lib/mira/m7-index.orig --bench 1` | `ns_per_op` and `checksum` |
| `cat /root/m7-perf-flamegraphs-src/m7-index.c` | the source, which is where the fix goes |

`perf` stays the learner's tool. A new profile after the fix goes to another file name.

## Sim pitfalls

- No PMU: `perf record` without `-e cpu-clock` may collect nothing useful or fail.
- `perf report` may print `unwind:` messages on stderr for the C library; redirect them.
- A learner who edits the source but does not run `make ... install` sees `speedup` stay near 1.
- The `strlen` of this program is a byte loop inlined into its caller, so its time is `normalize_key` self time.
- Recording again into `m7.perf.data` after the fix makes `t1-hot` and `t1-flame` fail: use another file name.
- `m7-ctl restart` gives a new PID: record again with the new one.

## If stuck

- Ask which box in the flame graph is wide and has nothing wide on top of it.
- Ask how many times `strlen` runs for one key of 4096 bytes.
- Ask what would let the compiler move that call out of the loop, and what stops it here.
