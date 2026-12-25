# M1 solution

Run these on the node (`docker exec -it clab-mira-compute-m1-process-lifecycle-node bash`; on macOS add `--context colima-mira-lab` after `docker`; the tutor's `Shell:` line is the same command).

## Task 1: Map the process tree

```sh
pstree -p
ps -eo pid=,ppid=,comm= | awk '$3 ~ /^m1-/ {printf "pid=%s ppid=%s comm=%s\n", $1, $2, $3}' > /root/results/m1-tree.txt
echo "init_comm=$(cat /proc/1/comm)" >> /root/results/m1-tree.txt
```

You see one `m1-root` (its parent is PID 1), two `m1-worker` children and one `m1-leaf` under each worker. PID 1 is
`tini`.

## Task 2: Watch exit and wait

```sh
leaf=$(pgrep -x m1-leaf | head -n1)
w=$(ps -o ppid= -p "$leaf" | tr -d ' ')
kill -TERM "$leaf"
sleep 1
cat /run/m1/reaped.log
printf 'pid=%s\nsignal=15\nreaper=%s\n' "$leaf" "$w" > /root/results/m1-reap.txt
```

The log line reads `signal=15 status=-1`: the leaf did not exit by itself, a signal ended it.

## Apply it all

```sh
mira lab solution --apply
```
