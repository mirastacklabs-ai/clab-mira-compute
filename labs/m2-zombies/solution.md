# M2 solution

Run these on the node (`docker exec -it clab-mira-compute-m2-zombies-node bash`; on macOS add `--context colima-mira-lab` after `docker`; the tutor's `Shell:` line is the same command).

## Task 1: Find the zombies and their parent

```sh
ps -eo pid,ppid,stat,comm | awk '$3 ~ /^Z/'
set -- $(ps -eo pid=,ppid=,stat= | awk '$3 ~ /^Z/ {print $1, $2; exit}')
n=$(ps -eo stat= | awk '$1 ~ /^Z/ {n++} END {print n+0}')
printf 'parent_pid=%s\nparent_comm=%s\nzombie_pid=%s\nzombies=%s\n' "$2" "$(cat /proc/$2/comm)" "$1" "$n" > /root/results/m2-parent.txt
```

The parent is `m2-spawner`. Its zombies have the same command name, because a forked child that never calls `exec`
keeps it. `kill -9` on a zombie changes nothing.

## Task 2: Stop the build-up and keep the service

Replace the line `/* TODO: setup */` with `signal(SIGCHLD, SIG_IGN);`:

```sh
sed -i 's|/\* TODO: setup \*/|signal(SIGCHLD, SIG_IGN);|' /root/m2-zombies-src/m2-spawner.c
make -C /root/m2-zombies-src install
m2-ctl restart
ps -eo stat= | awk '$1 ~ /^Z/ {n++} END {print n+0}'
```

The count drops to 0: the old parent exited, so `tini` adopted and reaped its zombies, and the new parent leaves
none.

Another fix is to collect the children inside the `for` loop, for example just before `tick();`:

```c
while (waitpid(-1, NULL, WNOHANG) > 0)
    ;
```

With this one a job can stay a zombie for up to half a second, until the next pass of the loop.

## Apply it all

```sh
mira lab solution --apply
```
