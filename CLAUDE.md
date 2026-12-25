# clab-mira-compute

The Linux Compute course (labs m1–m8) for mira-lab-core. Plan: `docs/plans/2026-12-25-compute-k0-k4.md`.
Lab briefs: `docs/plans/labs/mN.md`. Instructor kit: `teacher/`.

## Execution standard: parallel by default (owner's rule)

- Go all in with async, parallel execution through subagents. Never run independent work one item at a time.
- Dispatch every independent task in the same turn: authors, reviewers, the answer-key sync and CI. Start a review
  the moment a branch is pushed, while CI runs.
- Timing-sensitive lab runs (m5, m8: CPU contention, SLOs) can't share one VM in parallel, because the copies
  would disturb each other. Run their measurements as ONE parallel GitHub Actions matrix on separate runners
  (a temporary probe branch with a draft PR), not as back-to-back runs on the local VM.
- When investigating a flake, run enough copies at once to catch it in a single round, and make the failure path print
  its diagnosis to stdout before the first round. Core keeps only a step's stdout in its error.
- The orchestrator only waits on work that is actually running. If a step is blocked waiting on a result, start
  the next thing that doesn't depend on it.

## Course rules

- Core floor: `core: ">=0.3.0"`. `course.yaml` adds `teacher`, `show_allowlist` and `telemetry`. Labs set
  `telemetry: true` (m5: `false`, its timing margin needs a quiet VM) and `topology.defaults.kind: linux`, and run scripts as `sh /opt/lab/x.sh`.
- Lab VM: Colima profile `mira-lab` (context `colima-mira-lab`, from `mira vm up`). Lab runs take a slot with
  `.dev/vm-slot.sh` (2 at once; m5 and m8 take the whole VM); no lab runs there during a recording.
- Node image: `ghcr.io/mirastacklabs-ai/mira-compute-node:<version>` (debian:trixie-slim, tini). Fault apps
  compile at lab start.
- `expect.regex` sees raw stdout, so print values with `printf 'key=%s'`.
- Every check needs live process or state evidence. A hand-written answer file alone must fail.
- Thresholds follow plan §5: threshold ≥ 1.5 × worst fixed value and ≤ 0.5 × best broken value, measured over at least
  5 broken and 5 fixed runs on both architectures.
- The last hint stops one step before the answer. Source comments stay neutral (SPDX only).
- m8 reuses m2, m3 and m5 files byte-identically: `make sync-m8`, checked by `make sync-m8-check`.
- Never run two labs that pin the same CPU at once (m5 pins CPU 1, m8 pins CPU 2).

## Commands (containers only; install nothing on the host)

- `make lint` runs all checks; `make dev-mira` downloads core v0.3.0 into `.dev/mira` (checksum verified).
- After every lab edit: `.dev/mira course add ./`, or verify tests the old installed copy.
- `MIRA_LAB_HOME` must be under `$HOME` (Colima mounts only `$HOME`); use `.dev/<name>-home`, never `~/.mira`.
- Verify: `.dev/mira lab verify <lab-id> --course compute --context colima-mira-lab --verbose`; `--all` for the gate.
- CI: lint, then the image on amd64 and arm64, then a replay of every lab on ubuntu-24.04 and ubuntu-24.04-arm.
- `lab verify` names its containers `mira-verify-*` (`lab start` uses `clab-mira-compute-<lab>-node`) and hides
  solution stdout when the lab passes. Samplers must target the right name; CI steps run under `bash -e`.

## Workflow

- Opus plans and reviews (qa-reviewer, read-only, P0–P3); Sonnet implements. One git worktree per lab branch.
- Merge lab branches into `k0-k4`; PR #1 goes to main. Squash-merge and tag only after CI is green.
- Never touch clab-mira-rdma, `~/.mira`, the Colima `default` profile, or other sessions' containers.
- Stage files by name. Secrets go only in a gitignored `.env.local`.
