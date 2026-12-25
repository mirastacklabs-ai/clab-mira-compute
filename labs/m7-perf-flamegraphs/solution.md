# M7 solution

Run these on the node (`docker exec -it clab-mira-compute-m7-perf-flamegraphs-node bash`; on macOS add `--context colima-mira-lab` after `docker`; the tutor's `Shell:` line is the same command).

## Task 1: Profile the indexer

```sh
perf record -e cpu-clock -F 499 -g -p $(pgrep -x m7-index) -o /root/results/m7.perf.data -- sleep 10
perf report -i /root/results/m7.perf.data --stdio --no-children 2>/dev/null | head -40
perf script -i /root/results/m7.perf.data 2>/dev/null | stackcollapse-perf.pl | flamegraph.pl > /root/results/m7-flame.svg
printf 'hot_function=normalize_key\nself_pct=%s\n' \
  "$(perf report -i /root/results/m7.perf.data --stdio --no-children 2>/dev/null | awk '/normalize_key/ {print $1; exit}')" \
  > /root/results/m7-hot.txt
```

Nearly all self time is in `normalize_key`. `parse_record`, `hash_key` and `insert` hardly show.

## Task 2: Fix it and prove it

The loop condition calls `strlen(k)` before every character, so a 4096-byte key is scanned 4096 times. The compiler
cannot move the call out of the loop by itself, because the loop writes into `k`. Compute the length once:

```sh
sed -i 's/for (size_t i = 0; i < strlen(k); i++)/for (size_t i = 0, n = strlen(k); i < n; i++)/' \
  /root/m7-perf-flamegraphs-src/m7-index.c
make -C /root/m7-perf-flamegraphs-src install
m7-ctl restart
/usr/local/lib/mira/m7-index.orig --bench 1
m7-index --bench 1
```

Same `checksum`, and `ns_per_op` falls by more than a hundred times. A new profile spreads the time over
`hash_key`, `normalize_key`, `parse_record` and `insert`.

## Apply it all

```sh
mira lab solution --apply
```
