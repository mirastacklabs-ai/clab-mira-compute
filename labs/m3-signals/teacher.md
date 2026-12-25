# M3 teacher notes

## Learning goals

- Name the three dispositions of a signal: default, ignore, handler.
- Read and decode `SigIgn`, `SigCgt` and `SigBlk` in `/proc/<pid>/status`.
- Say what `fork` and `exec` keep: ignored signals stay ignored, caught signals go back to default.
- Say what a graceful `SIGTERM` shutdown does, and what `SIGKILL` loses.

## Concepts by task

- t1: bit masks (bit n-1 is signal n), `trap ''` in a launcher, inheritance across `exec`, the K&R idiom that keeps
  an inherited ignore.
- t2: a running process keeps its dispositions, so the service has to be restarted from a fixed launcher; drain,
  exit status, `SIGTERM` then `SIGKILL`.

## Checks

Measured on arm64 (colima-mira), 5 runs broken and 5 fixed for the service checks.

### t1-diag

Needs `ignored=` containing `SIGTERM`, `TERM` or `15`, `culprit=` containing `m3-run`, and `sigign=` equal to the
`SigIgn` mask of the running `m3-svc` or of the one started at deploy (saved in `/run/m3/boot-sigign`), so a file
written without reading `/proc` fails. Measured: `diag_ok=0` before, `diag_ok=1` after. The broken mask is
`0000000000004001` (`SIGHUP` and `SIGTERM`).

### t2-sigign

Bit 14 of `SigIgn` of the oldest running `m3-svc`. Measured: `term_ignored=1` broken, `term_ignored=0` fixed.
With the service stopped the value is `NA` and the check fails.

### t2-stop

Starts a second `m3-svc` with state in `/run/m3-probe` through `/usr/local/bin/m3-run`, sends it `SIGTERM` and times
the exit. It does not touch the learner's service. Measured: `stop_ms=99999` broken (no exit in 6 s), 1115 to 1142
fixed (1000 ms drain plus up to one 100 ms request). The bound is 5000.

## Sim pitfalls

- The first `m3-ctl restart` after the fix still takes 5 s: the old process still ignores `SIGTERM`.
- Editing `m3-run` without a restart passes `t2-stop` but not `t2-sigign`.
- `SigIgn` also shows bit 0 (`SIGHUP`). Keeping `trap '' HUP` is fine.
- The check needs the service running; after testing `m3-ctl stop`, the learner has to run `m3-ctl start`.
- Extra instances started by hand confuse the checks: run `pgrep -a -x m3-svc` and kill any extra instances.
- `mira lab reset` restores the fault.

## If stuck

- Ask which of default, ignore and handler the service has for `SIGTERM`, and which mask would show each.
- Ask who started `m3-svc`. `ps` shows `tini` as its parent, so point to `m3-ctl` and read what it runs.
- Show the difference between `SigIgn` and `SigCgt` before and after the fix.
