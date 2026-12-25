# M4: Load average vs CPU %

Level: L2. This node reports a high load average while its CPUs have little to do. Find out why, then clear it.

```sh
mira lab start compute/m4
docker --context colima-mira-lab exec -it clab-mira-compute-m4-load-vs-cpu-node bash   # macOS
docker exec -it clab-mira-compute-m4-load-vs-cpu-node bash   # Linux
```

The tutor's `Shell:` line gives the same command.

## Background

The load average is the average number of tasks that are either runnable (running or waiting for a CPU, state `R`)
or in uninterruptible sleep (state `D`). It is not a CPU percentage. `uptime` and `/proc/loadavg` show three
exponentially weighted moving averages, over 1, 5 and 15 minutes, so a change shows up gradually.

A task in state `S` sleeps and can be woken by any signal. It does not count. A task in state `D` sleeps until the
thing it waits for happens, and it counts even though it uses no CPU. `/proc/<pid>/wchan` names the kernel function
it is sleeping in.

On a real server a `D` task usually waits for block I/O or an NFS server. Some of those waits ignore every signal,
`kill -9` included, until the device or server answers. Other waits are killable: they ignore ordinary signals, but
a fatal one such as `SIGKILL` ends them. `ps` shows both as `D`.

This lab's VM has one kernel for all containers, so the load average covers the whole VM, not only your node. `ps`
shows only your node's processes.

## Task 1: Explain the load

Compare the load average with what the CPUs are doing: `uptime`, `cat /proc/loadavg`, `mpstat 1 3`, `pidstat 1 3`.
Then find the tasks in state `D` (`ps -eo pid,ppid,stat,wchan:32,comm`), read one `/proc/<pid>/wchan` and find
their parent.

Save `/root/results/m4-cause.txt`:

```text
state=<state letter of the stuck tasks>
meaning=<what that state is called>
pid=<PID of one of them>
count=<how many tasks are in it>
wchan=<kernel function they sleep in>
parent=<command name of their parent>
load1=<1 minute load average>
cpu_idle_pct=<idle CPU percentage>
```

Only `state`, `meaning`, `parent` and `pid` are checked. The other lines are for your own write-up.

## Task 2: Clear it

Try `kill -TERM` on one stuck task and look at it again. Then try `kill -KILL` and watch for a few seconds. Leave
no task in state `D`, and nothing that brings one back.

Check your work with `mira lab check`; `mira lab hint --check <check-id>` helps with one check.

## What's real vs modelled

| Real | Modelled or limited |
|---|---|
| The `D` state, `wchan` and the share of the load average it causes | The wait is a `vfork` that never ends, not slow storage or NFS |
| Signal delivery and killable waits | A disk or NFS wait may not be killable at all |
| The kernel of the lab VM does all of it | The load average includes every container on the VM |
