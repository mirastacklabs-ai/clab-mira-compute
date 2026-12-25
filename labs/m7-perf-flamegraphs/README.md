# M7: Perf and flame graphs

Level: L3. A service indexes records, and it is far slower than it should be. Find out where the CPU time goes.

```sh
mira lab start compute/m7
docker --context colima-mira-lab exec -it clab-mira-compute-m7-perf-flamegraphs-node bash   # macOS
docker exec -it clab-mira-compute-m7-perf-flamegraphs-node bash   # Linux
```

The tutor's `Shell:` line gives the same command.

## Background

`m7-index` takes a record, parses it, normalizes its key, hashes it and inserts it, in an endless loop on one CPU.
`m7-ctl status` shows its PID. The source is in `/root/m7-perf-flamegraphs-src/`.

### Sampling and tracing

Tracing (lab M6) records every event of a kind: every system call, for example. Sampling looks at the program many
times per second and notes what it is running at that moment. A function that uses 40% of the CPU time shows up in
about 40% of the samples. Sampling costs little, and it also sees code that makes no system calls.

### The event: cpu-clock, not cycles

`perf` normally samples on the `cycles` counter of the CPU's performance monitoring unit (PMU). Virtual machines
often expose no PMU, and this one does not. `-e cpu-clock` uses a kernel timer instead, which works everywhere.

### Call graphs

`-g` records the call chain of each sample. With frame pointers (the default of `-g`), perf follows a linked list
on the stack; the lab programs are built with `-fno-omit-frame-pointer` for that. Without frame pointers,
`--call-graph dwarf` copies part of the stack and unwinds it with debug information: it works on more binaries and
costs more. Function names come from the program's symbols; a library built without them shows up as `[unknown]`.

### Self and children

- **Self**: samples taken while the function's own instructions were running.
- **Children**: self plus everything it called.

A function with high children and low self only passes the work on. `perf report --no-children` sorts by self.

### Flame graphs

A flame graph draws all call chains at once. Each box is a function, and the box above it is what it called. The
**width** is the share of samples; the left-to-right order is alphabetical, not time. Look for wide boxes with
nothing wide on top of them.

## Task 1: Profile the indexer

1. Take a first look: `perf top -e cpu-clock -p $(pgrep -x m7-index)` (quit with `q`).
2. Record ten seconds with call graphs, then read the report:

   ```sh
   perf record -e cpu-clock -F 499 -g -p $(pgrep -x m7-index) -o /root/results/m7.perf.data -- sleep 10
   perf report -i /root/results/m7.perf.data --stdio --no-children 2>/dev/null | head -40
   ```

3. Draw the flame graph:

   ```sh
   perf script -i /root/results/m7.perf.data 2>/dev/null | stackcollapse-perf.pl | flamegraph.pl > /root/results/m7-flame.svg
   ```

   To open it, copy it to your machine and load it in a browser:
   `docker cp clab-mira-compute-m7-perf-flamegraphs-node:/root/results/m7-flame.svg .`

`2>/dev/null` hides unwinder messages that `perf` may print for the C library on some machines.

Keep `/root/results/m7.perf.data`: the checks compare your answers with it. Save `/root/results/m7-hot.txt`, with the function that has the most self time and its percentage:

```text
hot_function=<name>
self_pct=<percent from perf report>
```

### Recording again

If you changed the program before you made the first recording, put the original source back, rebuild, restart and
record again. Save your edited file first if you want to keep it.

```sh
cp /opt/lab/src/m7-index.c /root/m7-perf-flamegraphs-src/
make -C /root/m7-perf-flamegraphs-src install
m7-ctl restart
```

## Task 2: Fix it and prove it

Edit `/root/m7-perf-flamegraphs-src/m7-index.c`, then install and restart:

```sh
make -C /root/m7-perf-flamegraphs-src install
m7-ctl restart
```

A feeling that it got faster is not a measurement. `m7-index --bench 1` runs for one second and prints the CPU time
per record (`ns_per_op`) and a `checksum` of everything it produced. The unchanged program is kept beside it:

```sh
/usr/local/lib/mira/m7-index.orig --bench 1
m7-index --bench 1
```

The checksum must be the same, and `ns_per_op` much lower. Profile again to see where the time goes now, into a
new file (`-o /root/results/m7-after.perf.data`): the checks read your first recording.

Check your work with `mira lab check`; `mira lab hint --check <check-id>` helps with one check.

## What's real vs modelled

| Real | Modelled or limited |
|---|---|
| `perf` sampling the process on the lab VM's kernel | No hardware PMU: `cpu-clock` only, no cycles or cache misses |
| The flame graph, built from your own samples | The records are generated, not read from a file or the network |
| The speedup, measured on your machine | `ns_per_op` depends on the machine: compare the two binaries |
| The kind of bug: ordinary C that compiles without warnings | Small helpers are inlined, so their time counts as their caller's |
