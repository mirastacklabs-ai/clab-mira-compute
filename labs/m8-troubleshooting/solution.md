# M8 solution

Run these on the node (`docker exec -it clab-mira-compute-m8-troubleshooting-node bash`; on macOS add `--context colima-mira-lab` after `docker`; the tutor's `Shell:` line is the same command). The three faults are independent, so any order works.

## Task 1: Stop the process table growing

```sh
ps -eo pid,ppid,stat,comm | awk '$3 ~ /^Z/'
```

The zombies' parent is `m2-spawner`, which never calls `wait` (M2). Replace `/* TODO: setup */` with
`signal(SIGCHLD, SIG_IGN);`, rebuild and restart:

```sh
sed -i 's|/\* TODO: setup \*/|signal(SIGCHLD, SIG_IGN);|' /root/m8-troubleshooting-src/m2-spawner.c
make -C /root/m8-troubleshooting-src install
m2-ctl restart
```

A `waitpid(-1, NULL, WNOHANG)` loop inside the `for` loop works too.

## Task 2: Make the service stop gracefully

```sh
time m3-ctl stop                 # forced kill after 5 s
m3-ctl start
grep Sig /proc/$(cat /run/m3/pid)/status
cat /usr/local/bin/m3-run
```

`m3-run` runs `trap '' TERM HUP` before `exec`, so `m3-svc` inherits an ignored `SIGTERM` (M3). Remove the trap and
restart. The first restart still takes 5 s, because the old process still ignores the signal.

```sh
sed -i '/^trap /d' /usr/local/bin/m3-run
m3-ctl restart
```

## Task 3: Make the api fast again

```sh
top                              # press 1: one CPU is full
taskset -pc "$(pgrep -o -x m5-api)"
taskset -pc "$(pgrep -o -x m5-batch)"
cat /proc/"$(pgrep -o -x m5-batch)"/cgroup /sys/fs/cgroup/batch/cpu.weight /sys/fs/cgroup/api/cpu.weight
echo 1 > /sys/fs/cgroup/batch/cpu.weight
```

`m5-batch` shares a CPU with `m5-api` and its cgroup has weight 10000 against 100 (M5). Weight 1 passes, as
does moving the job to another CPU with `taskset -a -pc 3 "$(pgrep -x m5-batch)"`.

How far the batch group's weight must drop depends on the kernel's scheduler and the CPU count. On kernel 6.8 with
4 CPUs (arm64), weight 100 (equal shares) and weight 10 both passed t3 and t4; in CI on amd64, weight 100 missed t3.
Measure it on your machine.

Not enough: `chrt -i` on the job's threads (the group keeps its weight).
A cap such as `echo "3000 10000" > cpu.max` is not reliable: its period equals the API's.

## Task 4: Hold the SLO and report

```sh
watch cat /run/m8/slo            # wait for window_s=300 and good_pct >= 90
cat > /root/results/m8-incident.txt <<'END'
cause_1=zombies from m2-spawner never calling wait
cause_2=m3-run ignores SIGTERM, inherited across exec
cause_3=batch cgroup cpu.weight 10000 starves the api
fix_1=ignore SIGCHLD, rebuild and restart m2-spawner
fix_2=remove the trap from m3-run and restart m3-svc
fix_3=set batch cpu.weight to 1
detected_by=ps, /proc SigIgn, top, taskset, cpu.weight
END
```

`/run/m8/slo.why` names what each bad sample failed: `stale` (no fresh api stats), `wait` (the api waited for a CPU),
`zombie`, `term` (the service ignores `SIGTERM`), `down:<name>`, `stopped:<name>` or
`dup:m5-api` (more than one api runs).

## Apply it all

```sh
mira lab solution --apply
```

This takes about 6 minutes, most of it waiting for the SLO window. If the last step fails, it prints the CPU
layout, `/run/m8/slo`, the runs of good and bad samples, and how often each condition failed.
