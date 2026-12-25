# Tutor commands

The AI tutor looks at a running lab with its `show` tool. `show` runs one command on the lab node, and only if the
course's list admits it. No shell runs it, so there are no pipes, redirects, quotes or variables, and nothing it
admits changes the lab.

## What `show` can run

| Command | Why it is read-only |
|---|---|
| `ps` | Lists processes and threads from `/proc`. |
| `pstree` | Draws the process tree from `/proc`. |
| `top -b -n1` | One batch snapshot, then it exits: no interactive keys, so no kill or renice. |
| `uptime` | Prints the time and the load averages. |
| `vmstat` | Prints kernel counters; the sample count is 1 to 5. |
| `mpstat` | Prints per-CPU usage; the sample count is 1 to 5. |
| `pidstat` | Prints per-task usage; the option that starts a program (`-e`) is not admitted. |
| `cat /proc/*` | Reads the `/proc` and cgroup files listed below, and no others. |
| `ls` | Lists `/root/results`, and nothing else. |
| `cat /root/results/*` | Reads your own result files. It is always allowed. |

`cat` reads at most 4 files at a time, from:

- `/proc/{loadavg,stat,meminfo,uptime,cpuinfo,vmstat,schedstat,interrupts,softirqs}` and `/proc/pressure/*`;
- `/proc/<pid>/{status,stat,statm,cmdline,wchan,sched,schedstat,cgroup,io,limits,comm,stack}`;
- the cgroup files `cpu.{stat,max,weight,pressure}`, `memory.*`, `io.*` and `cgroup.procs`, at most 4 levels below
  `/sys/fs/cgroup`.

## What you run yourself

For anything outside the list, the tutor asks you to run the command in the node shell and paste the output. That
includes:

- `strace` and `perf`, which attach to the program they study;
- `taskset`, `chrt`, `pgrep` and `grep`;
- `free` and `iostat`, which this course leaves out;
- files under `/run`, `/var/log`, `/etc` and `/usr`, the lab's source directories, and per-thread files under
  `/proc/<pid>/task`.
