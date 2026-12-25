# M3 solution

Run these on the node (`docker exec -it clab-mira-compute-m3-signals-node bash`; on macOS add `--context colima-mira-lab` after `docker`; the tutor's `Shell:` line is the same command).

## Task 1: Find why the service will not stop

```sh
m3-ctl stop              # prints: m3-ctl: forced kill after 5 s
m3-ctl start
p=$(cat /run/m3/pid)
grep Sig /proc/$p/status
cat /usr/local/bin/m3-run
```

`SigIgn` has bit 14 (`0x4000`) set, so signal 15, `SIGTERM`, is ignored. `SigCgt` does not have it. The launcher
`/usr/local/bin/m3-run` runs `trap '' TERM HUP` and then `exec`s the service. The ignore survives `exec`, and the
service keeps it ignored.

```sh
printf 'ignored=SIGTERM\nsigign=%s\nculprit=/usr/local/bin/m3-run\n' "$(awk '/^SigIgn/ {print $2}' /proc/$p/status)" \
  > /root/results/m3-diagnosis.txt
```

## Task 2: Make it stop gracefully

```sh
sed -i '/^trap /d' /usr/local/bin/m3-run      # or edit the line to: trap '' HUP
m3-ctl restart
grep SigCgt /proc/$(cat /run/m3/pid)/status   # bit 14 is now caught
time m3-ctl stop                              # about 1 s
cat /run/m3/clean                             # clean_exit=1
m3-ctl start
```

The first `m3-ctl restart` still takes 5 s, because the old process still ignores `SIGTERM`.

## Apply it all

```sh
mira lab solution --apply
```
