# M4 teacher notes

## Learning goals

- Say that the load average counts runnable and uninterruptible tasks, and is not a CPU percentage.
- Find `D` tasks with `ps`, `/proc/<pid>/stat` and `/proc/<pid>/wchan`.
- Tell an I/O-style load from a CPU load with `mpstat` and `pidstat`.
- Say which signals can end a killable wait, and why some `D` waits cannot be ended at all.

## Concepts by task

- t1: load average, 1/5/15 minute averages, states `R`, `S` and `D`, `wchan`, VM-wide load versus container `ps`.
- t2: pending signals, killable sleep (`TASK_KILLABLE`), supervisors that restart workers.

Each worker calls `vfork`, and the child sleeps without ever calling `exec` or `_exit`. The parent waits in the
kernel (`wchan` `kernel_clone` on arm64) in a killable, uninterruptible sleep. The children are in state `S` and
are also named `m4-flush`.

## Checks

Measured on arm64 (colima-mira), 5 broken and 5 fixed runs. The checks count tasks in this container and never
read the load average.

### t1-cause

Needs `state=D`, a `meaning` containing `uninterruptible`, `parent=m4-flusher` and, as `pid`, a worker PID that
`/var/log/m4-flusher.log` lists as started. A copied answer file without a real PID fails. Measured: `cause_ok=0`
before (5 of 5, also with a filled-in file that has no PID or a wrong one), `cause_ok=1` after (5 of 5).

### t2-dstate

The highest number of `D` tasks in 3 samples, 1 s apart. Measured: `dstate_max=6` before (5 of 5),
`dstate_max=0` after (5 of 5).

### t2-supervisor

The number of `m4-flusher` processes. Measured: `supervisor=1` before (5 of 5), `supervisor=0` after (5 of 5).

## Sim pitfalls

- The load average rises over a minute or two after the start. Right after a start it can still be low.
- It also includes other labs on the same VM, so the number is rarely exactly 6.
- `pgrep -x m4-flush` lists the sleeping children too (state `S`). Count states, not names.
- Each killed and replaced worker leaves one orphaned child behind until the last `pkill`.

## If stuck

- Ask what `mpstat` says about idle CPU, then what else could be counted in the load.
- Ask the learner to sort `ps` output by the STAT column.
- For t2, ask what happened to the number of workers a few seconds after the kill, and who started the new one.
