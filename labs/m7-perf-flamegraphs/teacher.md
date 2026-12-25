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

Needs `hot_function=normalize_key` in `/root/results/m7-hot.txt`, and the recording `/root/results/m7.perf.data`
must show that symbol with the most self time of `m7-index`. Writing the answer file alone fails. `self_pct` is not
checked. Measured on arm64: `NA` in 5 broken runs, `normalize_key` in 5 fixed runs (99.7% to 99.8% self time).

### t1-flame

`/root/results/m7-flame.svg` must be larger than 1024 bytes, start as SVG or XML, hold a `flamegraph.pl` box for
`normalize_key`, and agree with the recording as above. Measured: `flame_ok=0` in 5 broken runs, `flame_ok=1` in 5
fixed runs.

### t2-output

The `checksum=` of the installed and the original binary must match. It covers the normalized keys and hashes of a
fixed set of 64 records, then changes each record and indexes it again, so a result cache keyed on the
record number fails. It passes in the broken state too (5 of 5 runs, and 5 of 5 fixed): it only guards the fix.

### t2-speedup

Original `ns_per_op` divided by installed `ns_per_op`, best of two one-second runs each, alternating, on the
service's CPU. `ns_per_op` is CPU time, so the running service does not distort it. Threshold `>= 10`. Measured on
arm64: 0.9 to 1.1 in 5 broken runs (about 4.2 ms per record), 494 to 513 in 5 fixed runs (about 8.5 us per record).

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
