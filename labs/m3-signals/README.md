# M3: Signals

Level: L2. A service called `m3-svc` will not stop when asked. Find out why, then fix it.

```sh
mira lab start compute/m3
docker --context colima-mira-lab exec -it clab-mira-compute-m3-signals-node bash   # macOS
docker exec -it clab-mira-compute-m3-signals-node bash   # Linux
```

The tutor's `Shell:` line gives the same command.

## Background

A signal is a short message from the kernel or another process. `kill -l` lists them with their numbers.
`kill <pid>` sends `SIGTERM` (15).

Each process has a **disposition** for every signal:

| Disposition | What happens |
|---|---|
| default | the kernel's action, for `SIGTERM` the process ends |
| ignore | the signal is thrown away |
| handler | a function in the program runs |

`SIGKILL` (9) and `SIGSTOP` cannot be ignored or handled.

`/proc/<pid>/status` shows the dispositions as hexadecimal bit masks: `SigIgn` (ignored), `SigCgt` (caught by a
handler) and `SigBlk` (blocked: held back until unblocked). Bit n-1 stands for signal n, so `0x1` is signal 1
(`SIGHUP`) and `0x2` is signal 2 (`SIGINT`). To test one signal in the shell:

```sh
echo $(( (0x0000000000000002 >> (2 - 1)) & 1 ))   # prints 1: signal 2 is in the mask
```

`fork` copies the dispositions to the child. `exec` resets caught signals to default, because the handler code is
gone, but **ignored signals stay ignored**. In a shell, `trap '' <SIG>` ignores a signal, `trap '<command>' <SIG>`
handles it and `trap - <SIG>` restores the default. Commands the shell starts inherit what it ignores.

Programs often respect an inherited ignore. The classic C idiom installs a handler and takes it back if the signal
was already ignored:

```c
if (signal(SIGTERM, on_term) == SIG_IGN)
        signal(SIGTERM, SIG_IGN);
```

`nohup` relies on this: it ignores `SIGHUP` and then runs your command, and a well-behaved command leaves it ignored.

A **graceful shutdown** means that on `SIGTERM` a service stops taking new work, finishes what is in flight, saves
its state and exits 0. `SIGKILL` gives no such chance: work in flight is lost. Stop tools usually send `SIGTERM`,
wait, then send `SIGKILL`.

## The service

| Item | Value |
|---|---|
| Program | `/usr/local/bin/m3-svc` |
| Control | `m3-ctl start`, `m3-ctl stop`, `m3-ctl restart` |
| State | `/run/m3/pid`, and `/run/m3/clean` after a clean exit |
| Log | `/var/log/m3-svc.log` |

## Task 1: Find why the service will not stop

Run `time m3-ctl stop`. It hangs for 5 s and kills the service by force. Start it again with `m3-ctl start`, read
its signal masks and find what set them.

Save `/root/results/m3-diagnosis.txt`:

```text
ignored=<name of the ignored signal that matters>
sigign=<SigIgn mask of the unfixed service, as shown in /proc>
culprit=<full path of the file that caused it>
```

## Task 2: Make it stop gracefully

Fix the cause and restart the service. `m3-ctl stop` must now return in about 1 s, and `/run/m3/clean` must say
`clean_exit=1`. Leave the service **running** at the end.

Check your work with `mira lab check`; `mira lab hint --check <check-id>` helps with one check.

## What's real vs modelled

| Real | Modelled or limited |
|---|---|
| Signals, dispositions, the `/proc` masks, `trap` and `exec` | The "requests" are a timer loop of 100 ms steps |
| The service's handler, its drain and its exit status | The drain is a fixed 1 s wait |
| `SIGTERM`, then `SIGKILL` after a timeout | `m3-ctl` stands in for a real service manager |
