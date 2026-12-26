# M5 solution

Run these on the node (`docker exec -it clab-mira-compute-m5-noisy-neighbour-node bash`; on macOS add `--context colima-mira-lab` after `docker`; the tutor's `Shell:` line is the same command).

## Task 1: Find the neighbour

```sh
cat /run/m5/stats
pidstat -u 1 3
p=$(pgrep -o -x m5-batch)
taskset -pc "$p"
cat /proc/"$p"/cgroup /sys/fs/cgroup/batch/cpu.weight
printf 'hog_comm=m5-batch\nhog_cgroup=%s\nhog_weight=%s\nshared_cpu=%s\n' "$(cut -d: -f3 /proc/"$p"/cgroup)" \
  "$(cat /sys/fs/cgroup/batch/cpu.weight)" "$(taskset -pc "$p" | awk -F': ' '{print $2}')" \
  > /root/results/m5-diagnosis.txt
```

`m5-batch` is in `/batch` with weight 10000, the service `m5-api` in `/api` with weight 100, both on CPU 1. While
both want the CPU the service gets about 1% of it.

## Task 2: Protect the api, keep the batch job

```sh
echo 1 > /sys/fs/cgroup/batch/cpu.weight
sleep 12
cat /run/m5/stats
```

The p99 falls to about 1.0 and the batch job still gets about 80% of the CPU, because the service needs only 20%.

A weight up to 10 also passes, as does moving the job to another CPU with
`taskset -a -pc 2 "$(pgrep -x m5-batch)"`.

How far the batch group's weight must drop depends on the kernel's scheduler and the CPU count. On kernel 7.3 with
8 CPUs, weight 100 (equal shares) missed the target; on kernel 6.8 with 4 CPUs, equal weights already met it (once
on the limit after a fresh start). Measure it on your machine.

Not enough: `chrt -i` on the job's threads (the policy acts inside its
group, and the group keeps weight 10000); a cap with a long period such as `echo "50000 100000" > cpu.max` (the job
still runs for 50 ms at a stretch). A 10 ms period such as `3000 10000` is not reliable: the period equals the
service's, so it depends on how the two timers happen to line up.

## Apply it all

```sh
mira lab solution --apply
```
