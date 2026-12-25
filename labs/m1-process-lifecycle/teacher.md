# M1 teacher notes

## Learning goals

- Read PID, PPID and command name from `ps`, `pstree` and `/proc/<pid>/status`.
- Say what `fork` copies and what `exec` replaces.
- Say why PID 1 matters: it adopts orphans and has to collect them.
- Say how a parent learns, through `wait`, whether a child exited or was killed.

## Concepts by task

- t1: the process tree, `comm`, `PPid`, PID 1 (`tini`) in a container.
- t2: signals end a process; the parent's `waitpid` gets the signal number; a supervisor restarts its child with a
  new PID.

## Checks

### t1-tree

Compares the saved `m1-root` and `m1-worker` lines with the live PID and PPID, and needs two `m1-leaf` lines whose
PPID is a live worker. Leaf PIDs are not compared, because t2 replaces one. Measured on arm64: `tree_ok=0` before,
`tree_ok=1` after.

### t1-init

Needs `init_comm=tini` in the tree file. Measured: `init_comm=NA` before, `init_comm=tini` after.

### t2-reap

Needs `pid`, `signal=15` and `reaper` to match one line of `/run/m1/reaped.log`. Measured: `reap_ok=0` before,
`reap_ok=1` after.

## Sim pitfalls

- PIDs belong to the container's PID namespace; `docker top` on the host shows other numbers.
- A restart of the lab changes every PID, so saved files become stale.
- Killing a worker instead of a leaf orphans its leaf to `tini`, and no new leaf replaces it. Run
  `mira lab reset` to start again.

## If stuck

- Ask the learner to name the parent of one leaf, then the parent of that parent.
- For t2, ask who is told when a child dies, and where this program writes it down.
- A killed leaf's PID is gone from `ps` at once; it has to be noted before the `kill`, or read from the log.
