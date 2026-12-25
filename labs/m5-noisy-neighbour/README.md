# M5: Scheduler and cgroups (noisy neighbour)

Level: L3. A small service answers slowly because something else wants the same CPU. Find it, then protect the
service without killing the other job.

```sh
mira lab start compute/m5
docker --context colima-mira-lab exec -it clab-mira-compute-m5-noisy-neighbour-node bash   # macOS
docker exec -it clab-mira-compute-m5-noisy-neighbour-node bash   # Linux
```

The tutor's `Shell:` line gives the same command.

## Background

Each CPU has its own run queue. The scheduler picks who runs next, and shares the CPU between the tasks that want
it. A task can be pinned to some CPUs (`taskset -pc <pid>` shows which).

With cgroup v2, the CPU is shared between groups first, then between the tasks inside each group:

- `cpu.weight` (1 to 10000, default 100) is a share. It matters only while groups compete for the same CPU: two
  busy groups with weights 100 and 300 get 25% and 75%. A group alone on a CPU gets all of it.
- `cpu.weight.nice` sets the same thing on the `nice` scale (-20 to 19). `nice` itself ranks tasks only against
  others in the same group.
- `cpu.max` is a cap, "quota period" in microseconds: `50000 100000` allows 50 ms of CPU in every 100 ms. When the
  quota is used up the group is throttled until the next period, even if the CPU is idle. `cpu.stat` counts it
  (`nr_throttled`, `throttled_usec`).
- `SCHED_IDLE` (`chrt -i`) is a scheduling policy for tasks that should run only when others in their group do not
  want the CPU.
- `/proc/<pid>/cgroup` names the group of a process. Its files are under `/sys/fs/cgroup/`.

The service here handles one request every 10 ms, and each needs 2 ms of CPU. Its latency metric is the **stretch**:
the time a request takes divided by the CPU time it used. 1.0 means it was never interrupted, 3.0 means it waited
twice as long as it worked. A wait of up to 5 ms to get onto the CPU is ordinary scheduling delay and is not
counted; a longer one is counted in full, and requests that pile up behind it count too. A ratio stays comparable
between fast and slow machines. Every second the service writes `p99_stretch`, `p50_stretch`, the number of requests
(`n`, up to the last 1000) and a timestamp to `/run/m5/stats`.

## Task 1: Find the neighbour

Read the p99 in `/run/m5/stats`. Find what else uses the service's CPU, which cgroup each process is in, and with
what weight. Useful: `taskset -pc`, `top` (press 1), `pidstat -u 1`, `cat /proc/<pid>/cgroup`.

Save `/root/results/m5-diagnosis.txt`:

```text
hog_comm=<command name of the other job>
hog_cgroup=<its cgroup path, from /proc/<pid>/cgroup>
hog_weight=<that cgroup's cpu.weight>
shared_cpu=<the CPU number both run on>
```

## Task 2: Protect the api, keep the batch job

Make the other job best-effort: the service's p99 stretch must be at most 1.5, while the job keeps running and
keeps getting CPU (at least 500 ms of CPU time in 2 s). Stopping, freezing or killing it does not count. Not
every way of lowering its priority is enough: measure after each change, and allow about 10 seconds for the p99
window to refresh.

Check your work with `mira lab check`; `mira lab hint --check <check-id>` helps with one check.

## What's real vs modelled

| Real | Modelled or limited |
|---|---|
| The Linux scheduler and cgroup v2, in the container's own cgroup namespace | Both jobs are small demo programs |
| Weights, quotas, throttling and CPU pinning behave as on a server | Latencies depend on the VM, so the check uses a ratio |
| Each request's CPU time and wall time are measured | A wait of 5 ms or less before a request starts is left out of its stretch |
| | Both jobs are pinned to one CPU so the lab does not disturb other labs |
