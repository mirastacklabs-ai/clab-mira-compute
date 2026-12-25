# M1: Process lifecycle

Level: L1. Nothing is broken here: you observe a small family of running processes.

```sh
mira lab start compute/m1
docker --context colima-mira-lab exec -it clab-mira-compute-m1-process-lifecycle-node bash   # macOS
docker exec -it clab-mira-compute-m1-process-lifecycle-node bash   # Linux
```

The tutor's `Shell:` line gives the same command.

## Background

A Linux process is born, runs, exits and is collected:

1. `fork` makes a copy of the calling process: same program, same open files, a copy of its memory, a new PID. The
   copy's parent PID (PPID) is the caller.
2. `exec` replaces the program inside a process. The PID and PPID stay; the code, memory and command name change.
3. `exit`, or a fatal signal, ends the process. The kernel keeps its PID and exit status until the parent asks.
4. `wait` is the parent asking. It tells the parent whether the child exited (and with which status) or was killed
   (and by which signal).

`/proc/<pid>/` is the kernel's view of one process. In `/proc/<pid>/status`, `Name:` is the command name, `State:`
is what it is doing, `Pid:` and `PPid:` place it in the tree. `/proc/<pid>/comm` is the command name alone, and
`/proc/<pid>/cmdline` is the command line the program was started with. A new child carries its parent's name until it
runs `exec`, or renames itself with `prctl(PR_SET_NAME)`. Here `m1-leaf` gets its name from `exec`, while `m1-root`
and `m1-worker` rename themselves, which changes `comm` but not `cmdline`. So `cat /proc/<pid>/comm` and
`cat /proc/<pid>/cmdline` differ for a worker.

If a parent exits first, its children are orphans, and PID 1 adopts them. PID 1 must then `wait` for them, so a
container needs a PID 1 that does. Here it is `tini`. Lab M2 builds on this.

## Task 1: Map the process tree

Find every process whose name starts with `m1-`, and how they are related. Useful: `ps -eo pid,ppid,stat,comm`,
`pstree -p`, `cat /proc/<pid>/status`.

Save `/root/results/m1-tree.txt` with one line per `m1-*` process and one line for the name of PID 1:

```text
pid=<n> ppid=<n> comm=<name>
init_comm=<name of PID 1>
```

## Task 2: Watch exit and wait

Send `SIGTERM` to one `m1-leaf`. Its parent collects it, writes a line to `/run/m1/reaped.log` and starts a new
leaf one second later.

Save `/root/results/m1-reap.txt`:

```text
pid=<PID of the leaf you killed>
signal=15
reaper=<PID of the process that collected it>
```

Check your work with `mira lab check`; `mira lab hint --check <check-id>` helps with one check.

## What's real vs modelled

| Real | Modelled or limited |
|---|---|
| The processes, `fork`, `exec`, `wait`, signals and `/proc` | The PIDs are the container's PID namespace view |
| The kernel of the lab VM does all of it | That kernel is shared by every container in the VM |
