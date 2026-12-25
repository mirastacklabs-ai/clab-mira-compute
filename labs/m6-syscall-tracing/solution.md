# M6 solution

Run these on the node (`mira lab shell node`).

## Task 1: The report never appears

```sh
strace -f -tt -T -p "$(pgrep -x m6-report)"   # Ctrl-C to stop
```

It repeats `openat(AT_FDCWD, "/etc/m6/report.conf", O_RDONLY) = -1 ENOENT`, then sleeps 200 ms.

```sh
printf 'blocking_syscall=openat\nerrno=ENOENT\npath=/etc/m6/report.conf\n' > /root/results/m6-report-diag.txt
mkdir -p /etc/m6
echo output=/root/results/m6-report.txt > /etc/m6/report.conf
sleep 1
cat /root/results/m6-report.txt
```

The report reads `status=ok generated=<unix seconds>` and is rewritten every 2 seconds.

## Task 2: The worker is stuck

```sh
pid=$(pgrep -x m6-worker)
strace -f -tt -p "$pid"                        # Ctrl-C to stop
for t in /proc/$pid/task/*; do echo "$t $(cat $t/wchan) $(cat $t/syscall)"; done
```

All three threads are in `futex`. Two wait with `FUTEX_WAIT_PRIVATE` on two different addresses: each holds one mutex
and wants the other. The third is the main thread, waiting in `pthread_join` for them to finish. Nothing can wake any
of them: a lock-order deadlock. The fix is in the code: every thread must take the locks in the same order
(and the start-up barrier, which makes both take their first lock, must go).

```sh
printf 'blocking_syscall=futex\nthreads_blocked=3\ncause=lock-order deadlock\n' > /root/results/m6-worker.txt
```

## Apply it all

```sh
mira lab solution --apply
```
