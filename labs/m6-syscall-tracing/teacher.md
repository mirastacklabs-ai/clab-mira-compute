# M6 teacher notes

## Learning goals

- Attach `strace` to a running process and read a line: syscall, arguments, return value, `errno`, time.
- Use `-f` to see every thread, `-e trace=` to filter and `-c` to summarise.
- Find a silently retried failure, and a deadlock, without source code or logs.
- Read `/proc/<pid>/task/*/wchan` and `syscall`, and say what `strace` costs.

## Concepts by task

- t1: syscalls, `errno`, retry loops that log nothing, `openat` (arm64 has no `open`).
- t2: threads, mutexes, `futex` wait, lock order, why a deadlock uses no CPU and never ends.

## Checks

### t1-diag

Needs `blocking_syscall` `open` or `openat`, `errno=ENOENT` and `path=/etc/m6/report.conf`. Measured on arm64 (CI
adds amd64): `diag_ok=0` in 5 broken runs, `diag_ok=1` in 5 fixed runs.

### t1-report

Age in seconds of the report's `generated=` time, limit 10. The value is `NA` unless the config file exists,
`m6-report` is running and `generated=` advances within 6 s, so a hand-written report does not pass and a stopped
program gives `NA`. Measured on arm64 (CI adds amd64): `NA` in 5 broken runs, 0 to 1 in 5 fixed runs; `NA` for a
hand-written report, and for a stopped or killed program.

### t2-diag

Needs `blocking_syscall=futex`, `threads_blocked` of 2 or 3 (two deadlocked threads, plus `main` in `pthread_join`)
and a `cause` containing `deadlock`, `lock order` or `lock-order`. Measured on arm64 (CI adds amd64): `worker_ok=0`
in 5 broken runs, `worker_ok=1` in 5 fixed runs.

## Sim pitfalls

- Only one tracer per process: a second `strace -p` fails with "Operation not permitted" until the first stops.
- `strace -p` without `-f` on the worker shows only the main thread, waiting on the others.
- The first field of `/proc/<pid>/task/*/syscall` is a number that differs by architecture (`futex` is 98 on arm64,
  202 on amd64). The name of the `wchan` function differs between kernel versions.
- A typo in the config line leaves the program retrying: `strace` then shows the config being read every 200 ms.
- The two threads meet at a barrier after their first lock, so the deadlock is certain. Changing only the lock
  order in the source copy still hangs: the barrier must go too.
- The slow-connect case (waiting on the network) is not part of this lab.

## If stuck

- t1: ask what the program does between two identical lines, and what `= -1` means.
- t2: ask how many threads the process has, then what each one waits for. Compare the futex addresses.
- Ask who could wake a thread that waits for a lock, and what that thread is doing now.
