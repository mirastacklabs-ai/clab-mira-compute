# M6: Syscall tracing

Level: L2. Two programs on the node are alive, quiet and doing nothing useful. They log no errors. Find out what
each one is waiting for, from the outside.

```sh
mira lab start compute/m6
docker --context colima-mira-lab exec -it clab-mira-compute-m6-syscall-tracing-node bash   # macOS
docker exec -it clab-mira-compute-m6-syscall-tracing-node bash   # Linux
```

The tutor's `Shell:` line gives the same command.

## Background

A program cannot open a file, sleep, or wait for a lock by itself. It asks the kernel with a **system call**
(syscall). `strace` shows those requests as they happen. A silent program still has to make them.

### Reading one line of strace

```text
10:26:10.037945 connect(3, {sa_family=AF_INET, sin_port=htons(5432), sin_addr=inet_addr("127.0.0.1")}, 16) = -1 ECONNREFUSED (Connection refused) <0.000034>
```

| Part | Meaning |
|---|---|
| `10:26:10.037945` | When the call started (`-tt`) |
| `connect(...)` | The syscall and its arguments, decoded: here a file descriptor and the address to connect to |
| `= -1` | The return value. `-1` means it failed; a file descriptor or a byte count means it worked |
| `ECONNREFUSED (...)` | The error number (`errno`) of a failed call, and its text |
| `<0.000034>` | Seconds spent inside the call (`-T`) |

A line ending in `<unfinished ...>` is a call that has not returned: the program is waiting in it. Its rest is printed
later as `<... name resumed>`. When you attach to a sleeping program, the first line may say
`restart_syscall(<... resuming interrupted ...>)`: the kernel is continuing the call that attaching interrupted.

### Useful options

| Option | Does |
|---|---|
| `-p <pid>` | Attach to a running process. Stop with Ctrl-C; the process carries on |
| `-f` | Follow all threads and child processes. Lines are marked `[pid <thread id>]` |
| `-e trace=connect,read` | Show only these syscalls |
| `-tt`, `-T` | Time of day, and time spent in each call |
| `-c` | No lines, only a summary per syscall when you stop: calls and errors |
| `-c -w` | The same summary, counting wall-clock time (plain `-c` counts CPU time spent in the kernel) |

### What strace costs

strace uses `ptrace`: the kernel stops the traced thread when it enters and again when it leaves each syscall, and
strace has to run each time. A program that makes many syscalls can become many times slower. Use it to diagnose a
stuck or broken program, not on a busy production path.

### Threads and locks

A process can have several threads. Each has its own ID under `/proc/<pid>/task/`, and each can wait for something
different. `strace -p` without `-f` shows only one of them.

A mutex in a C program is a number in memory. Taking a free one needs no syscall. If it is taken, the thread sleeps in a
syscall until the holder wakes it; find which. The address in that call tells you which lock.

### The same answer from /proc

- `/proc/<pid>/task/<tid>/wchan`: the kernel function the thread sleeps in.
- `/proc/<pid>/task/<tid>/syscall`: the syscall it is in. The first field is the syscall **number**, then the
  arguments in hex. Numbers differ between CPU architectures; `strace` gives you the name.

Reading them does not stop the process.

## Task 1: The report never appears

The process `m6-report` should keep a report file up to date. There is no report and its log is empty. Find the
syscall it keeps repeating, the error it gets and the path.

Save `/root/results/m6-report-diag.txt`:

```text
blocking_syscall=<syscall name>
errno=<error name>
path=<path>
```

Then fix it. The program expects its config file to hold one line:

```text
output=/root/results/m6-report.txt
```

Create it and watch the report appear and stay fresh.

## Task 2: The worker is stuck

The process `m6-worker` should touch `/run/m6/heartbeat` every second. It never has. Find what every one of its
threads is waiting in, and why that wait cannot end. Fixing it needs a code change, so only diagnose it.

Save `/root/results/m6-worker.txt`:

```text
blocking_syscall=<syscall name>
threads_blocked=<number of blocked threads>
cause=<one phrase>
```

Check your work with `mira lab check`; `mira lab hint --check <check-id>` helps with one check.

## What's real vs modelled

| Real | Modelled or limited |
|---|---|
| The syscalls, `errno` values, threads, locks, `ptrace` and `/proc` | The two programs are small, built to be stuck |
| `strace` attaches to live processes, because the lab node is privileged | On other systems, attaching can need extra rights |
| You run `strace` yourself | The tutor does not run it for you |
