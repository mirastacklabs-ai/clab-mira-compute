# M2 teacher notes

## Learning goals

- Say what a zombie is: an exited child whose status its parent has not collected.
- Say why a zombie cannot be killed, and what removes it.
- Fix a parent with `waitpid` or by ignoring `SIGCHLD`, and say what each one gives up.
- Say what happens to orphans and why PID 1 must reap.

## Concepts by task

- t1: state `Z` and `<defunct>`, PPID, `/proc/<pid>/status`, a child without `exec` keeps the parent's name.
- t2: `SIGCHLD`, `SIG_IGN` and `SA_NOCLDWAIT`, `waitpid` with `WNOHANG`, adoption by PID 1.

## Checks

### t1-parent

Needs `parent_comm=m2-spawner` and a `parent_pid` that `/run/m2/pids.log` lists, so the answer stays right after a
restart of the service. Measured: on arm64, `parent_ok=0` before (10 runs, and 0 with a made-up `parent_pid=1`), `parent_ok=1` after
(5 runs).

### t2-zombies

The highest number of zombies that are at least 2 s old (`etimes`), over 3 samples 1 s apart. The age limit lets a
`waitpid` loop pass, although it leaves each job a zombie for up to 500 ms. A freshly restarted unfixed service
still fails: its first zombie is 2 s old by the third sample. Measured: on arm64, unfixed `zombies_max=40` at the cap (5 runs) and `zombies_max=1` right after a restart
(5 runs); fixed with `SIG_IGN`, `zombies_max=0` (5 runs).

### t2-running

The increase of `jobs=` in 2 s, so that stopping the service does not count as a fix. `NA` when no `m2-spawner`
runs. Measured: on arm64, unfixed `jobs_delta=4` right after a restart (5 runs) and 0 at the cap (5 runs); fixed,
`jobs_delta=4` (5 runs).

## Sim pitfalls

- About 20 s after start the unfixed service reaches 40 zombies and starts no more jobs, so `t2-running` fails too.
  That is the safety cap, not a second fault.
- `signal(SIGCHLD, SIG_IGN)` changes nothing until the source is rebuilt and the service restarted.
- A `waitpid` loop placed at the `TODO: setup` line, before the `for` loop, runs once and collects nothing.
- PIDs belong to the container's PID namespace; `docker top` on the host shows other numbers.

## If stuck

- Ask who the parent of one zombie is, and what that parent is doing.
- Ask what information the kernel is keeping for a dead child, and for whom.
- If the source is broken, copy it again: `cp /opt/lab/src/m2-spawner.c /root/m2-zombies-src/`.
