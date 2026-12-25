# M2: Zombies and orphans

Level: L2. A small job service is filling the process table with dead processes.

```sh
mira lab start compute/m2
docker --context colima-mira-lab exec -it clab-mira-compute-m2-zombies-node bash   # macOS
docker exec -it clab-mira-compute-m2-zombies-node bash   # Linux
```

The tutor's `Shell:` line gives the same command.

## Background

A child's life ends in two steps:

1. The child calls `exit` (or a fatal signal ends it). The kernel frees its memory and closes its files, but keeps
   its PID and exit status.
2. The parent calls `wait` or `waitpid`, reads the status, and the kernel removes the entry.

Between the two steps the child is a **zombie**: state `Z` in `ps`, shown as `<defunct>`. It runs no code and holds
no memory, only a slot in the process table. `kill -9` does nothing to it, because there is nothing left to kill.
Enough zombies use up the PIDs, and then nothing can `fork`.

The kernel sends the parent `SIGCHLD` when a child ends. A parent can use it in two ways:

- **Collect the status.** Call `waitpid(-1, NULL, WNOHANG)` in a loop until it returns no more children. `WNOHANG`
  means "do not block". A loop is needed because several deaths can produce one `SIGCHLD`. Put the call where it
  runs again and again: in the program's main loop, or in a `SIGCHLD` handler.
- **Say you never want it.** `signal(SIGCHLD, SIG_IGN)`, or `sigaction` with the `SA_NOCLDWAIT` flag, tells the
  kernel to discard children as they exit. No zombie appears, and `wait` can no longer tell you how a child ended.
  The default action of `SIGCHLD` also does nothing visible, but it is not the same: the zombies stay until `wait`.

Setting either one does not remove zombies that already exist.

If a parent exits first, its children are **orphans**, and PID 1 adopts them. PID 1 then has to `wait` for them,
also for the ones that are already zombies. In this container PID 1 does.

## The service

The job service (`m2-ctl`) starts a short job in a child process every 500 ms. It writes `jobs=<jobs started>` to `/run/m2/jobs`
once a second. Control it with `m2-ctl start`, `m2-ctl stop` and `m2-ctl restart`. The source is in
`/root/m2-zombies-src/`.

## Task 1: Find the zombies and their parent

Find the dead processes and the process that should collect them. Useful: `ps -eo pid,ppid,stat,comm`, `pstree -p`,
`cat /proc/<pid>/status`. Try `kill -9` on one zombie and look again.

Save `/root/results/m2-parent.txt`:

```text
parent_pid=<PID of the parent>
parent_comm=<command name of the parent>
zombie_pid=<PID of one of its zombies>
zombies=<how many zombies you saw>
```

## Task 2: Stop the build-up and keep the service

Fix the service's source in `/root/m2-zombies-src/` so that finished jobs are reaped, then rebuild and restart:

```sh
make -C /root/m2-zombies-src install
m2-ctl restart
```

The old zombies disappear when their parent exits: PID 1 adopts and reaps them. The service must still run jobs.

Check your work with `mira lab check`; `mira lab hint --check <check-id>` helps with one check.

## What's real vs modelled

| Real | Modelled or limited |
|---|---|
| The zombies, `fork`, `wait`, `SIGCHLD`, orphan adoption and `/proc` | The PIDs are the container's PID namespace view |
| The leak and the zombies it leaves | The service stops at 40 children in the process table, to protect the shared VM's PIDs |
| A real leak runs until `pids.max` or `pid_max` is reached | The jobs only burn about 10 ms of CPU each |
