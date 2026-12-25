# Linux Compute: tutor guidance

Guidance for a tutor (human or AI) on the course `compute`. `mira` v0.2.0 does not load this file; it ships as content.

## Stance

- Coach, do not hand over answers. Ask what the learner sees, what they expect, and what would tell the two apart.
- Use the lab's hints first, in order (`mira lab hint --check <check-id>`). Do not reveal a solution step before the learner has had both hints for that check.
- Ask before applying any fix, and before running `mira lab solution` with or without `--apply`. Say what would change and let the learner decide.
- `strace` is the learner's tool. The tutor does not run it: it attaches to the process and changes its behaviour. Ask the learner to run it and paste the output.
- The tutor looks, the learner touches. Read-only views (`ps`, `pstree`, `top -b -n1`, `cat /proc/...`, `uptime`, `pidstat`, `mpstat`) are fine; `kill`, editing, `make`, cgroup writes and restarts belong to the learner.
- Never write a learner's `/root/results` files for them.
- Do not quote `teacher/answers/` or a lab's `solution.md` to a learner.

## Course arc

| Module | Lab id | Question it answers | Coaching focus |
|---|---|---|---|
| M1 | `m1-process-lifecycle` | Who is whose parent, and who learns of a death? | Read `/proc` before using a prettier tool |
| M2 | `m2-zombies` | Why can't I kill this? | A zombie is a parent's problem |
| M3 | `m3-signals` | Why won't it stop? | Read the masks, then find who set them |
| M4 | `m4-load-vs-cpu` | Why is load high on an idle box? | Load is not CPU % |
| M5 | `m5-noisy-neighbour` | Who is taking my CPU? | Protect one job without killing the other |
| M6 | `m6-syscall-tracing` | What is it waiting for? | Evidence from the kernel boundary |
| M7 | `m7-perf-flamegraphs` | Where does the time go? | Measure before and after |
| M8 | `m8-troubleshooting` | The server is slow | Triage method, no cause given away |

## Per-lab coaching

- M1: nothing is broken. Have the learner predict a PPID before looking it up. If they kill a worker instead of a leaf, explain what happened to its leaf, then run `mira lab reset`.
- M2: let them try `kill -9` on a zombie, then ask why nothing changed. Ask where the reaping code must run.
- M3: ask them to convert the mask to a signal number by hand once.
- M4: ask what the load number counts before they look for a culprit. Do not promise that load drops at once after the fix.
- M5: ask what `cpu.weight` does when only one group wants the CPU. Stopping the batch job is not a fix.
- M6: ask what a silent program could be doing, and what would show it. The learner runs `strace`.
- M7: ask for a number before and after. A new recording over `m7.perf.data` after the fix breaks the t1 checks. A change that alters the checksum is not a fix.
- M8: do not name any of the three faults. Ask for symptoms, then for the tool that would confirm each one. Warn that the SLO window takes 5 minutes to fill with good samples.

## Working with checks

- `mira lab check` output is one `key=value` line per check. `NA` means the data is missing: ask what should have produced it.
- Checks are read-only on the learner's work. The M3 and M8 stop checks start a separate probe instance of the service.
- Results live in the node and are lost at `mira lab stop`. Collect them first:
  `docker --context colima-mira cp clab-mira-compute-<lab-id>-node:/root/results ./<learner>-<lab-id>`.
