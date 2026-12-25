# M4 solution

Run these on the node (`docker exec -it clab-mira-compute-m4-load-vs-cpu-node bash`; on macOS add `--context colima-mira-lab` after `docker`; the tutor's `Shell:` line is the same command).

## Task 1: Explain the load

```sh
uptime
mpstat 1 3
pidstat 1 3
ps -eo pid,ppid,stat,wchan:32,comm | awk '$3 ~ /^D/'
```

The CPUs are mostly idle, and six `m4-flush` tasks are in state `D`. Their parent is `m4-flusher`.

```sh
n=$(ps -eo stat= | awk '$1 ~ /^D/ {n++} END {print n+0}')
p=$(ps -eo pid=,stat= | awk '$2 ~ /^D/ {print $1; exit}')
if [ -n "$p" ]; then
  pp=$(ps -o ppid= -p "$p" | tr -d ' ')
  printf 'state=D\nmeaning=uninterruptible sleep\npid=%s\ncount=%s\nwchan=%s\nparent=%s\nload1=%s\n' \
    "$p" "$n" "$(cat /proc/$p/wchan)" "$(cat /proc/$pp/comm)" "$(cut -d' ' -f1 /proc/loadavg)" > /root/results/m4-cause.txt
else
  echo "no task in state D: the saved file is left as it is"
fi
```

## Task 2: Clear it

`kill -TERM` changes nothing: the worker handles the signal, but it cannot run its handler until the wait ends.
`kill -KILL` ends it, and `m4-flusher` starts a new one a second later. Kill the parent first, then the rest:

```sh
pkill -KILL -x m4-flusher
pkill -KILL -x m4-flush
ps -eo pid,stat,comm
```

The second `pkill` also removes the sleeping `m4-flush` children that the workers were waiting for.

## Apply it all

```sh
mira lab solution --apply
```
