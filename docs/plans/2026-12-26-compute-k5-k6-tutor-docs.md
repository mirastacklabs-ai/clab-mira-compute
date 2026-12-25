# Compute K5–K6: AI tutor, panel and telemetry, documentation site, release v0.2.0

> **For agentic workers:** the controller (main session) runs P0 and T1 serially, then dispatches the whole of wave 1
> (T2–T6, V1–V7, TL1–TL3, D0–D12) in one turn, in parallel. Then it runs:
>
> - the gate G1;
> - wave 2, in parallel: the tutor, panel and dashboard quality pass Q1 (two labs at a time), the CI timing matrix
>   TL4 and the review QA1;
> - the fixes Q2, in parallel;
> - the harness sessions E1 and E2;
> - the release R1–R4, serially.
>
> Each worker reads only this file and the files its task names. Steps use checkbox (`- [ ]`) syntax.

**Goal:** ship course `compute` v0.2.0 on mira-lab-core v0.3.0. When it ships, these work end to end:

1. **The AI tutor.** It has a course `teacher:` text, a least-privilege `show_allowlist`, and a complete `teacher.md`
   for every lab. A role-played quality pass tunes it, and it is tested in Claude Code and in opencode on a free
   model.
2. **The training panel and telemetry, as in RDMA.** `mira lab panel` is checked for every lab. Grafana dashboards
   come from core's F5 host exporter and work on both architectures and in CI.
3. **A full mkdocs-material documentation site** with the same layout as RDMA's, published to the GitHub wiki.
4. **A release** that `mira course add compute` installs on core v0.3.0, and on v0.3.1 once that is tagged.
5. **The defects the video planner found are fixed** (V1–V6).

Then the video session (`~/mira-rdma-launch/plans/COURSE-VIDEOS.md`) can record every lab with the tutor, the panel
and the dashboards on camera.

**Architecture:** the repo stays content-only: no Go code.

- The tutor is core's `mira mcp`. The course adds text (`teacher/instructions.md`, `labs/*/teacher.md`) and a
  narrowing of core's read-only command registry (`show_allowlist`).
- Telemetry is core's: `mira lab start` injects a host-exporter sidecar, VictoriaMetrics and Grafana. The course adds
  `dashboards/*.json`.
- The docs come from one source, `docs/`. The lab pages include each lab's `README.md` (the task sheet), never
  `solution.md` or `teacher.md`.
- Every gap that needs core goes into a core issue (V7), not into this release.

**Spec and references (read-only):**

- The previous plan, whose format and Lab contract still apply:
  [2026-12-25-compute-k0-k4.md](2026-12-25-compute-k0-k4.md).
- Core v0.3.0, at `/Users/aarvee/repos/github/public/mira-lab-core`:
  - `labspec/course.go`;
  - `internal/allowlist/registry.go`;
  - `internal/mcp/{tools,server,guard}.go` and `internal/mcp/teacher/instructions.md`;
  - `internal/hostexporter/exporter.go`, `internal/telemetry/telemetry.go`;
  - `internal/panel/{panel.go,static/panel.js}`;
  - `docs/reference/cli.md`;
  - `docs/plans/2026-12-25-c2-course-manifest-telemetry.md` (F4/F5, Decision 4).
- RDMA, the model, at `/Users/aarvee/repos/github/public/clab-mira-rdma`:
  - `mkdocs.yml`, `docs/` (including `gui/panel.md` and `gui/grafana.md`) and `tools/wiki/`;
  - `.github/workflows/docs.yml` and `images/dev/docs/Dockerfile`;
  - `docs/specs/p8-tutor-plan.md`, Task 13;
  - `labs/m2-traffic-classes/teacher.md`, for its per-check format.
- The video runbook: `/Users/aarvee/mira-rdma-launch/plans/COURSE-VIDEOS.md`, §1, §2 item 9, §4 and §5.

## Global Constraints

Repeat this section verbatim in every dispatch.

- **Mac safety.** Install nothing on the host. Lint, docs builds, image builds and the wiki generator run in
  containers on Colima. These host tools are already present and fine to use: `curl`, `shasum`, `tar`, `git`, `gh`,
  `claude` and `opencode`. `.dev/mira` is a checksum-verified download into the gitignored `.dev/`, not an install.
- **Compute's own lab VM.** Colima profile `mira-lab`, docker context **`colima-mira-lab`** (arm64, 4 CPUs, 8 GiB),
  created by core v0.3.0 `mira vm up` (`.dev/core-0.3.0/mira`).
  - Every lab run for this plan, and later for the videos, uses it.
  - Pass the context explicitly every time: `--context colima-mira-lab` to `mira`, `docker --context
    colima-mira-lab` for docker, and `MIRA_DOCKER_CONTEXT=colima-mira-lab` in every shell and MCP config.
  - Never rely on the global docker context: other sessions' `colima start` switches it.
  - The shared `colima-mira` is no longer used.
  - Never start, stop or edit any Colima profile (`default`, `mira`, `mira-storage`, `mira-lab`). If `mira-lab` is
    down, report it to the controller.
- **The Colima `default` profile** (context `colima`) runs builds and lint only. Never modify it.
- **At most 2 labs at once** on `colima-mira-lab`, across all workers.
  - m5 and m8 each run with no other CPU-burning lab (m5, m7, m8) beside them.
  - Never run two labs that pin the same CPU. m5 pins CPU 1, m8 pins CPU 2, m7 pins CPU 3.
  - Each worker has its own `MIRA_LAB_HOME`. With telemetry it also has its own `MIRA_GRAFANA_PORT`: worker A 13001,
    worker B 13002.
  - Panel ports are 13101 and 13102. 13100 is the video panel's port: never use it.
- **`MIRA_LAB_HOME` must be under `$HOME`.** Use `<worktree>/.dev/<task>-home`, never `~/.mira` or `~/.mira-lab`.
- **Never touch:**
  - `/Users/aarvee/repos/github/public/clab-mira-rdma` or its wiki (copying text from it is fine; writing to it is
    not);
  - `~/.mira`;
  - the core repo (read-only; issues are filed only in R4);
  - `~/mira-rdma-launch` (the video session's repo).
- **Waiters:** at most one per job. It exits on failure, on success, or when the job dies:
  `until grep -qE "FAIL|ERROR|level=fatal|Traceback|exit [1-9]|^PASS" "$LOG" || ! pgrep -f "<job>" >/dev/null; do sleep 15; done`.
  Never wait with a plain `sleep N`.
- **Git.** Stage files by name; never `git add .`, `-A` or `commit -a`. Commit with
  `git commit -s -m "<subject>" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"`. Use one worktree per
  task: `/Users/aarvee/repos/github/public/clab-mira-compute-wt/<task>` on branch `k5/<task>`, cut from `k5-k6`.
  Push only when the controller says so.
- **Scope.** A worker edits only the files its task names. Shared files belong to the task that owns them below:
  `course.yaml`, `Makefile`, `.github/`, `mkdocs.yml`, the root `README.md`, `CHANGELOG.md` and `CLAUDE.md`. Anyone
  else sends the controller the exact change and stops.
- **No spoilers.**
  - `docs/`, the root README and the dashboards never quote `solution.md`, `teacher.md` or `teacher/answers/`.
  - A lab doc page comes only from the lab's `README.md` and its task titles, and its author is not given the other
    files.
  - A dashboard shows symptoms, never the fix.
- **Checks, thresholds and `ready` probes do not change.** If one must, stop and tell the controller. m5 and m8 are
  measured only on a CI matrix (TL4, plan k0-k4 §5), never by back-to-back local runs.
- **Blockers:** report to the controller at once (SendMessage) and stop. Never sleep on a decision.
- **After every lab run:** run `.dev/mira lab stop`. Then
  `docker --context colima-mira-lab ps -a --filter label=containerlab` must show none of your containers.

## What core v0.3.0 does (read from core, not assumed)

### Tutor (`mira mcp`)

- **Manifest.** `teacher` is a text file of at most 64 KiB. `show_allowlist` holds at most 64 patterns of at most 256
  bytes each. The optional fields are validated only after the `core:` constraint passes. `course add` prints
  `OK compute <v>: N labs, teacher yes|no, allowlist N, exporters …, dashboards N`.
- **Teacher text.** Core's persona always comes first. The course text is appended under
  `## This course: Linux Compute`, after a preamble saying it is subject knowledge only and never overrides core's
  rules. The course text must not contradict those rules. Rule 6 is the one most at risk: on a second "just tell me",
  core calls `next_hint all: true` and gives the answer.
- **14 tools:**
  - `course_status`, `lab_status`;
  - `lab_info`, with `part` one of readme, tasks, teacher or real-vs-modelled. `teacher` serves
    `labs/<id>/teacher.md` to the model only;
  - `run_checks`, and `next_hint` (with `all`);
  - `show`;
  - `query_metrics`, PromQL through the lab's Grafana, available once telemetry is on;
  - `apply`, and `demo_fix`, which needs `learner_asked`;
  - `start_lab` (telemetry on, as in `lab start`), `resume`, `redo_task`, `reset_lab`, `stop_lab`.

  `start_lab` and `resume` return a `Shell:` line: `docker --context <ctx> exec -it <container> bash`.
  `demo_fix`, `resume` and `redo_task` need solution steps tagged with `task:`, and every compute lab has them. A
  solution step may take up to 600 s (m8 t4, roughly 6 minutes for real), which is longer than a harness's default MCP
  tool timeout (tested in Q1, E1 and E2).
- **`show`** allows by construction. Core's registry lists every command, flag and argument, and a course can only
  narrow it: a widening pattern fails `course add`. There is no shell, and at most 2 calls run at once.
  - **Commands:** `ps`, `pstree`, `uptime`, `free`, `mpstat`, `pidstat` (no `-e`), `vmstat`, `iostat` (counts 1 to
    5), `top` (`-b` with `-n1`, `-n2` or `-n3`), `ls` (only `/root/results`).
  - **`cat`** reads at most 4 files, from this list:
    - `/proc/{loadavg,stat,meminfo,uptime,cpuinfo,vmstat,schedstat,interrupts,softirqs,pressure/*}`;
    - `/proc/<pid>/{status,stat,statm,cmdline,wchan,sched,schedstat,cgroup,io,limits,comm,stack}`;
    - cgroup `cpu.{stat,max,weight,pressure}`, `memory.*`, `io.*` and `cgroup.procs`, at most 4 levels below
      `/sys/fs/cgroup`;
    - `/root/results/<name>`.

    The course pattern `cat /proc/*` stands for all the /proc and cgroup kinds above. `cat /root/results/*` is always
    allowed.
  - **Never allowed by any course:** `taskset`, `chrt`, `strace`, `perf`, `pgrep`, `grep`, and files under `/run`,
    `/var/log`, `/etc`, `/usr` (for example `m3-run`) or `/root/<lab>-src`. Nor are `/proc/<pid>/task/<tid>/…`,
    `/proc/<pid>/syscall` or `/proc/<pid>/fd` (see V6).

### CLI

There is **no `mira lab shell`**. The commands are course add, check, export, forget, list, redo, remove, resume and
use; lab check, hint, list, panel, reset, solution, start, status and stop; and vm up, down and status. A shell on the
node is a plain `docker exec` (see V1).

### Panel (`mira lab panel`)

- It listens on 127.0.0.1, port 13100 by default (`--port`).
- API: `/api/status`, `/api/check`, `/api/hint`, `/api/course`, `/api/course/resume` and static files. There is
  **no solution endpoint**. A hint shows only once it is revealed, on the same counter as the CLI and the tutor.
- The theme is the MiraStack light theme. There is no dark mode and no theme switch.
- **There is no URL deep link and no kiosk mode.** The view is chosen at the first page load: the Lab view when a lab
  is active, the Course view otherwise. Later changes need a click on the tabs.
- With telemetry and no `swd`, the panel frames **one** course dashboard: the first `*.json` in name order, as
  `/d/<uid>?kiosk&refresh=2s`. It does not frame a board per lab.

### Grafana (13.3.2)

- Anonymous Viewer access, with no login form.
- `GF_USERS_DEFAULT_THEME=light` and `GF_SECURITY_ALLOW_EMBEDDING=true`.
- The minimum refresh is 2 s.
- The URL `/d/<uid>?kiosk&theme=light&refresh=5s&from=now-10m&to=now` opens a board without clicks. TL1 confirms
  `theme=light` and `kiosk` on this version.

### Telemetry (F5)

- With `telemetry: {exporters: [host], dashboards: dashboards/}`, `lab start` injects three nodes:
  `mira-host-exporter` (`ghcr.io/mirastacklabs-ai/mira-host-exporter`, port 9102), VictoriaMetrics (a 2 s scrape)
  and Grafana.
- **Only the exporter is scraped.** Lab nodes are not, so a course cannot publish its own metrics.
- **`lab verify` never injects telemetry.**
- There is one active lab per home and context, and the Grafana port is per context. Parallel labs therefore need
  different `MIRA_GRAFANA_PORT` values.
- Metric families, each with the prefix `mira_`:
  - `host_cpu_seconds_total{cpu,mode}`, `host_context_switches_total`, `host_forks_total`;
  - `host_procs_running`, `host_procs_blocked`;
  - `host_load1`, `host_load5`, `host_load15`, `host_memory_bytes{field}`;
  - `host_pressure_seconds_total{resource,kind}`;
  - `host_disk_*`, `host_net_*`;
  - `cgroup_cpu_usage_seconds_total{container}`, `cgroup_cpu_throttled_seconds_total{container}`;
  - `cgroup_memory_bytes{container}`, `cgroup_pressure_seconds_total{container,resource,kind}`;
  - `host_source_up{source}`.

  `container` is the first 12 hex digits of the docker id. Only container scopes are read: not the cgroups nested
  inside a container, such as m5's `/batch` and `/api`.

### Older core

- `checkCore` runs before anything is replaced. On core 0.2.0 it fails with
  `compute needs mira-lab-core >=0.3.0; this is 0.2.0`.
- Bare `course add compute` fetches `releases/latest/download/course.tar.gz`.
- `mira doctor` on v0.3.0 flags an incompatible course.
- R3 verifies all of this.

### v0.3.1

Core's `c3-release-polish` branch is not tagged yet. It touches only `release.yml`, `app/course.go` and `app/lab.go`
(the resume notice). The tutor, telemetry and panel are the same as in v0.3.0.

## Review Focus

1. **The allowlist is least privilege.**
   - Every entry is read-only by the registry.
   - Every entry serves a read that some `teacher.md` names.
   - Nothing reads lab sources, launchers or the answer key.
2. **The course text and `teacher.md` never contradict core's persona.** The last hint, and the last step of the
   ladder, stops one step before the answer.
3. **No answers in `docs/` or the dashboards.**
   - Lab pages include only `labs/<id>/README.md`.
   - Dashboards show symptoms only.
4. **The docs claim only what was tested:** harnesses, core versions, architectures, dashboard signals and video
   URLs.
5. **CI runs, in containers:**
   - `mkdocs build --strict` and the wiki generator;
   - every dashboard query returns data on both architectures;
   - the panel API.
6. **No check, threshold or probe changed.** With telemetry on, m5 and m8 keep the §5 margin (TL4), or they stay
   with telemetry off (D33).
7. **Version 0.2.0 everywhere:** `course.yaml`, all 8 topology image tags, the image, the git tag and the CHANGELOG.
8. **The V1–V6 defects are fixed** with nothing left over:
   - no `lab shell` anywhere;
   - no learner-facing `grep -c` count that exits 1 at zero;
   - the m1 README matches the `prctl` code.

## Decisions

Numbering continues from plan k0-k4 (D1–D15). D16, D24 and D25 are the owner's approved defaults.

| # | Decision | Why |
|---|---|---|
| D16 | Version **0.2.0**, `core: ">=0.3.0"`. | New manifest fields and a raised floor are a minor bump. Core v0.2.0 users cannot take it. |
| D17 | `course.yaml` adds `teacher`, `show_allowlist` (D18) and `telemetry: {exporters: [host], dashboards: dashboards/}`. Labs set `telemetry: true`, except per D33. No `vm:` block. | The tutor, the panel and the dashboards are the goal. `mira vm up` already made `mira-lab`. |
| D18 | The allowlist is exactly: `ps`, `pstree`, `top -b -n1 ...`, `uptime`, `vmstat`, `mpstat`, `pidstat`, `cat /proc/*`, `ls`. Left out: `free`, `iostat`, `top -n2/-n3`. | It covers every read in the 8 `solution.md` files that core can admit (table below), and every entry is read-only by construction. |
| D19 | The learner covers whatever `show` cannot read. `teacher.md` lists it under `## Learner runs`, with the exact command to ask for. Each ladder step that needs such a read tells the tutor to ask the learner to run it and paste the output, never to guess (V6). | No core change. In the videos the learner types anyway. `strace` and `perf` stay learner tools by design (concept §9). |
| D20 | `teacher.md` keeps its 5 headings. Each check gets **Proves**, **Evidence** (a `show` command, a dashboard panel or "learner runs …"), **Ask**, **Misconceptions** and **Ladder**. A new `## Learner runs` section is added. | The RDMA D89 format, which `lab_info part: teacher` serves. Measured values stay. |
| D21 | `lab.yaml` hints are reworded, never added or removed: exactly 2 per check. Hint 2 names the place, never the value or the edit. | Hints are not checks, so no measurement is needed. |
| D22 | `teacher/instructions.md` is rewritten for the MCP tutor, at most 12 KiB. It defers to core on demos and on "just tell me". Opus writes it. | Today it says v0.2.0 does not load it. |
| D23 | Quality pass, as in RDMA's D91. For each lab, a Sonnet learner role-plays a new graduate against a headless `claude -p` tutor on `.dev/mira mcp --course compute`. The same run checks the panel and the board (Q1). | One lab instance tests the tutor, the panel and Grafana together. |
| D24 | Tested harnesses: Claude Code, and opencode with the free model `opencode/deepseek-v4.1-flash-free`, the video harness. The docs claim only these two. | Owner default. |
| D25 | mkdocs-material in a container, `squidfunk/mkdocs-material:9.7.7@sha256:51b87149d227691486b5f08993d28c65ca7e4990010664b697265b8e6fcd5287`. `--strict` runs in CI. On `v*` tags the site is published to the **GitHub wiki**, generated from `docs/`. Pages stays off. | Owner default, as RDMA's D84. Compute's wiki repo does not exist yet: the user creates its first page once. |
| D26 | `tools/wiki/` is copied from RDMA with `REPO` set to compute. The AI tutor wiki page is the generated `docs/tutor.md`. | One generator. RDMA has no hand-written wiki pages. |
| D27 | `exclude_docs: /plans/` in `mkdocs.yml`. | Plan links to `../../concept.md` would fail `--strict`. |
| D28 | Video and playlist links start as placeholders (`<!-- video: cpuN -->`, `<!-- playlist -->`), listed by `make video-links`. A docs-only PR in this repo fills them in later (K7). | COURSE-VIDEOS forbids the video session from editing course repos. |
| D29 | The CI core matrix is `[0.3.0]`. `0.3.1` is added the day it is tagged. | Both versions are proven without waiting on core. |
| D30 | `make tutor-smoke`: a POSIX sh JSON-RPC driver on `.dev/mira mcp --course compute`. It runs `initialize`, `course_status` (8 labs), `lab_info teacher` ×8, `show ps -ef` and `cat /proc/1/status` on m1, a refused `kill 1`, then `stop_lab`. It reads until the last response id arrives, with no sleeps. | A proof of the tutor wiring that needs no model. |
| D31 | Dashboards: `dashboards/00-overview.json` (uid `compute-overview`; the first by name, so the panel frames it) and `m1.json`…`m8.json` (uid `compute-mN`). They use only the v0.3.0 families, with a `container` variable, and refresh every 5 s. | The panel frames only the first board by name. The per-lab boards are reached by Grafana deep links (V5). |
| D32 | Core v0.3.0 cannot export: per-process or per-cgroup schedstat run delay, zombie and D counts, the nested `/batch` and `/api` cgroups, m5's p99 and m8's SLO. These stay in the CLI, tutor and panel views, and go into the core issue (V7). | No claim the exporter cannot back. Rejected: naming a lab image `mira-host*` so the legacy scrape picks it up. It is a hack, and it also writes `topology.json`. |
| D33 | m5 and m8 turn telemetry on only if TL4 shows the §5 margin holding with it on, on both architectures. Otherwise they keep `telemetry: false` in v0.2.0. | The three injected containers are unpinned and can land on CPUs 1 and 2: the VM has 4 CPUs and the runners 4 vCPUs. Checks are not loosened to fit. |
| D34 | The docs nav gains **GUI: Lab panel, Telemetry and dashboards**. There is no TopoViewer page. | Every compute lab is one node. |
| D35 | The node image tag goes up to `0.2.0` even though the Dockerfile does not change (V2). | `make version-check` requires the course version to equal every topology tag. An installed course pins its image literally (k0-k4). Re-tagging is cheaper than relaxing the rule. |
| D36 | The shell line in READMEs and docs is `docker exec -it clab-mira-compute-<id>-node bash`, with `--context colima-mira-lab` on macOS (V1). | Core has no `lab shell` command. This is the same line the tutor prints. A `mira lab shell` request goes into V7. |
| D37 | Learner-facing counts use `awk '… {n++} END {print n+0}'` in place of `grep -c` (V3). The `lab.yaml` probes and steps keep `grep -c` inside `[ "$(…)" … ]`, where its exit status is ignored. | `grep -c` prints 0 and exits 1, so a fixed lab looks failed: `[exit 1]` in the tutor's `apply`, red in opencode. Probes are not changed. |

### Allowlist coverage, and what the learner runs (V6)

| Lab | `show` can read (D18) | Learner runs and pastes (D19) | Needs core (V7) |
|---|---|---|---|
| m1 | `pstree -p`; `ps -eo pid=,ppid=,comm=`; `cat /proc/<pid>/{comm,cmdline,status}` (comm vs cmdline shows the `prctl` rename) | `cat /run/m1/reaped.log` | `/run/<lab>` state reads |
| m2 | `ps -eo pid,ppid,stat,comm`; `cat /proc/<pid>/{comm,status}` | the source (it is the fix site, so tutor-blind by design) | — |
| m3 | `cat /proc/<pid>/status` (`SigIgn`, `SigCgt`); `ps -eo pid,ppid,comm` | `cat /run/m3/pid /run/m3/clean`; `/usr/local/bin/m3-run` (the culprit, so tutor-blind by design) | `/run/<lab>` state reads |
| m4 | `uptime`; `mpstat 1 3`; `pidstat 1 3`; `vmstat 1 3`; `ps -eo pid,ppid,stat,wchan:32,comm`; `cat /proc/<pid>/{wchan,stack}`; `cat /proc/loadavg /proc/pressure/cpu` | — | — |
| m5 | `pidstat -u -w 1 3`; `cat /proc/<pid>/{cgroup,sched,schedstat}`; `cat /sys/fs/cgroup/{batch,api}/{cpu.weight,cpu.stat,cpu.max}` | `cat /run/m5/stats` (p99); `taskset -pc`; `chrt -p` (`/proc/<pid>/sched` shows `policy`) | `/run/<lab>`, `taskset -p`, `chrt -p` |
| m6 | `ps -L -o tid,stat,wchan:32,comm -p <pid>`; `cat /proc/<pid>/{wchan,stack,status}` | `strace` (by design); `/proc/<pid>/task/*/wchan`; `/proc/<pid>/syscall`; `/etc/m6` | per-thread `/proc`, `/proc/<pid>/syscall` |
| m7 | `top -b -n1`; `pidstat -u 1 3`; `cat /root/results/m7-hot.txt` | `perf record/report` (by design); `m7-index --bench 1` | — |
| m8 | `top -b -n1`; `ps -eo …`; `cat /proc/<pid>/{status,cgroup,schedstat}`; the cgroup `cpu.weight` files | `cat /run/m8/slo /run/m8/slo.why`; `taskset -pc` | `/run/<lab>`, `taskset -p` |

Never core: `strace` and `perf` attach to or change the target. Sources, launchers, `/etc` and `/var/log` reveal the
fix or are outside the lab state.

### Dashboard signals (D31, D32; TL1 confirms each)

| Board | Panels from v0.3.0 families | Not exported (CLI, tutor or panel instead) |
|---|---|---|
| overview | run queue (`host_procs_running`) against the CPU count; `host_load1/5/15`; CPU busy % by mode; context-switch rate; fork rate; PSI some/full for each resource | — |
| m1 | fork rate, procs running | the process tree |
| m2 | fork rate (spawner churn), container CPU | zombie count |
| m3 | container CPU, forks on restart | signal masks |
| m4 | `load1` high with idle CPU; `procs_running`; `procs_blocked` (TL1 checks it, because the vfork D-state is not iowait and may read 0, which the lesson then names); CPU PSI | D count, `wchan` |
| m5 | container CPU; container CPU PSI; `cgroup_cpu_throttled_seconds_total` (a `cpu.max` cap); host run queue | schedstat wait, `/batch` vs `/api`, p99 |
| m6 | container CPU near 0; context switches | syscalls (`strace`) |
| m7 | container CPU, about 1 CPU before the fix and less after | the flame graph (`perf`) |
| m8 | the overview's panels for the lab container, CPU PSI, fork rate | zombie count, the SLO |

## Tasks

ETAs are wall-clock offsets from the start of P0, at agent pace. **∥** means parallel within its wave; **S** means
serial. Wave 1 shares 2 VM slots, taken in this order: TL1 first, then T2, then V3 and V4 (a quick run each), then
T6. The other wave-1 tasks need no VM.

| Task | What | Who (model) | Mode | Depends on | ETA |
|---|---|---|---|---|---|
| P0 | Preflight | controller | S | — | 0:00–0:10 |
| T1 | Branch; version 0.2.0 and image tag (V2); `course.yaml`; `MIRA_VERSION` 0.3.0; `CLAUDE.md` | controller | S | P0 | 0:10–0:30 |
| T2 | Allowlist proof on live labs | Sonnet | ∥ (VM) | T1 | 0:30–1:10 |
| T3.1–T3.8 | `teacher.md` and hint pass, one per lab, built around the V6 limits | 8 × Sonnet | ∥ | T1 | 0:30–1:15 |
| T4 | Course text `teacher/instructions.md` | Opus | ∥ | T1 | 0:30–1:00 |
| T5 | README sections: tutor, panel and dashboards, install | Sonnet | ∥ | T1 | 0:30–0:50 |
| T6 | `make tutor-smoke` and its CI step | Sonnet | ∥ (VM) | T1 | 0:30–1:15 |
| V1 | Replace `mira lab shell node` in 8 READMEs and 8 `solution.md` files | Haiku | ∥ | T1 | 0:30–0:50 |
| V3 | Learner-facing `grep -c` counts in m2 and m4 (README and `solution.md`; m8 if present) | Haiku | ∥ (VM, short) | T1 | 0:30–0:50 |
| V4 | m1 README: names come from `prctl`, not from `exec` | Sonnet | ∥ (VM, short) | T1 | 0:30–0:55 |
| V5 | Video deep links: `make video-urls`, board naming, the panel shot recipe | Sonnet | ∥ | TL1 | 1:00–1:30 |
| V7 | Draft the core issue (registry, exporter, panel, `lab shell`) | Opus | ∥ | T1 | 0:30–1:00 |
| TL1 | Telemetry spike: series, labels, m4 `procs_blocked`, Grafana `kiosk` and `theme` | Sonnet | ∥ (VM) | T1 | 0:30–1:00 |
| TL2 | Dashboards: `00-overview` and m1–m8 | 2 × Sonnet | ∥ | TL1 | 1:00–1:45 |
| TL3 | `dash-check`, `panel-check`, and the CI `telemetry` job (2 arches × 8 labs) | Sonnet | ∥ | T1; runs after TL2 | 0:30–1:45 |
| D0 | Docs skeleton: `mkdocs.yml`, docs image, Make targets, wiki tool, CI docs job, `docs.yml` | Sonnet | ∥ | T1 | 0:30–1:15 |
| D1–D8 | Learner page per lab | 8 × Haiku | ∥ | T1 | 0:30–0:50 |
| D9 | Home, Getting started, Install (`mira vm up`; Linux) | Sonnet | ∥ | T1 | 0:30–1:15 |
| D10 | AI tutor, Troubleshooting, FAQ | Sonnet | ∥ | T1 | 0:30–1:15 |
| D11 | Labs index, Compatibility, Reference | Sonnet | ∥ | T1 | 0:30–1:15 |
| D12 | GUI pages (Lab panel, Telemetry and dashboards), Metrics reference, CHANGELOG | Sonnet | ∥ | TL1 | 1:00–1:45 |
| G1 | Merge wave 1; lint, docs, checks on m1; push; draft PR | controller | S | wave 1 | 1:45–2:15 |
| TL4 | m5/m8 timing with telemetry on: CI matrix of 2 arches × 2 labs × 5 replicas | controller (probe branch) | ∥ (CI) | G1 | 2:15–3:15 |
| Q1 | Tutor, panel and board quality pass, 8 labs, at most 2 at once | 8 × Sonnet learner | ∥ in pairs | G1 | 2:15–4:45 |
| QA1 | Read-only review | qa-reviewer (Opus) | ∥ | G1 | 2:15–2:45 |
| Q2 | Fix the Q1, QA1 and TL4 findings; apply D33 | Sonnet × n, Opus (course text) | ∥ | Q1, QA1, TL4 | 4:45–5:15 |
| E1 | Claude Code session on m3 | Sonnet learner | ∥ | Q2 | 5:15–6:00 |
| E2 | opencode (free model) session on m2 | Sonnet learner | ∥ | Q2 | 5:15–6:00 |
| D13 | Fill in the harness table, transcript and Compatibility rows | Sonnet | S | E1, E2 | 6:00–6:15 |
| R1 | Final CI, QA2, squash-merge | controller, qa-reviewer | S | D13 | 6:15–7:00 |
| R2 | Tag v0.2.0, release, publish the wiki | controller | S | R1 | 7:00–7:45 |
| R3 | Verify the release on cores 0.3.0, 0.3.1 (if tagged) and 0.2.0 | controller | S | R2 | 7:45–8:15 |
| R4 | File the core issue, hand off to video, empty the VM, clean up | controller | S | R3 | 8:15–8:30 |

About 8.5 hours in total. The long poles are Q1, which runs two labs at a time on one 4-CPU VM, and the two full CI
runs. TL4 runs on GitHub runners while Q1 holds the local VM.

### P0: Preflight (serial, controller)

- [ ] **Host tools.** `command -v claude opencode gh curl shasum` finds all five. `gh auth status` is OK.
  `opencode models` lists the free model. Record the output of `claude --version` and `opencode --version`.
- [ ] **VMs.**
  - `docker --context colima-mira-lab info` reports aarch64, 4 CPUs and cgroup v2.
  - `docker --context colima-mira-lab ps -a` is empty.
  - The `default` VM has at least 5 GB free. Read it, without changing anything, with
    `docker --context colima run --rm alpine df -h /`.
- [ ] **Images and core.**
  - `docker manifest inspect ghcr.io/mirastacklabs-ai/mira-host-exporter:0.3.0` lists amd64 and arm64.
  - `.dev/mira` is v0.3.0.
  - Download v0.2.0, checksum-verified, into `.dev/mira-0.2.0/`.
  - Check for a v0.3.1 tag with `gh release list -R mirastacklabs-ai/mira-lab-core`.
- [ ] **Owner.** The decisions are approved as defaults. Note one outward step for the owner, which is not blocking:
  create the first page in the compute repo's Wiki tab. If it is not there by R2, skip the wiki publish and report
  it. Do not wake the owner.

### T1: Branch and version (serial, controller)

- [ ] `git switch -c k5-k6 main`.
- [ ] Write `course.yaml` as below. T2 may narrow `show_allowlist`, and D33 may switch m5 or m8 back to
  `telemetry: false`.

  ```yaml
  # SPDX-License-Identifier: Apache-2.0
  id: compute
  title: Linux Compute
  version: 0.2.0
  core: ">=0.3.0"
  requires: []
  teacher: teacher/instructions.md
  show_allowlist:
    - "ps"
    - "pstree"
    - "top -b -n1 ..."
    - "uptime"
    - "vmstat"
    - "mpstat"
    - "pidstat"
    - "cat /proc/*"
    - "ls"
  telemetry:
    exporters: [host]
    dashboards: dashboards/
  ```

- [ ] Create `dashboards/00-overview.json` as a stub; TL2 replaces it.
- [ ] Set `telemetry: true` in all 8 `lab.yaml` files.
- [ ] In `make contract-check`, change the rule "telemetry off" to "telemetry set".
- [ ] **V2:** set all 8 topology image tags to `:0.2.0` (D35) and `MIRA_VERSION := 0.3.0`, then run
  `make version-check`.
- [ ] Add `dashboards/` to `course.tar.gz` and to `validate`.
- [ ] `CLAUDE.md`: core floor `>=0.3.0`, VM `colima-mira-lab`, telemetry on.
- [ ] `make image image-smoke LAB_DOCKER="docker --context colima-mira-lab"`. The Dockerfile is unchanged; only the
  tag is new.
- [ ] `make lint`. Its `validate` step prints `OK compute 0.2.0: 8 labs, teacher yes, allowlist 9, exporters host,
  dashboards 1`.
- [ ] Commit by file name, create the worktrees, and dispatch the whole of wave 1 in one turn.

### T2: Allowlist proof (parallel, Sonnet; edits only `docs/reference/tutor-commands.md`)

- [ ] **Prove each read.** For every "`show` can read" cell, start the lab under the VM slot rules and run the same
  argv with `docker --context colima-mira-lab exec <container> <argv>`.
  - The output must hold the evidence `teacher.md` relies on.
  - Write one line per entry: the command, the labs that use it, and why it is read-only.
- [ ] **Try to widen the list.** Add each of these to a scratch copy of `course.yaml`: `free`, `iostat`,
  `taskset -p 1`, `cat /run/m5/stats`, `cat /etc/m6/report.conf`, `cat /usr/local/bin/m3-run`,
  `cat /proc/1/environ`.
  - Each one must be refused by `course add`, or matched by no pattern.
  - Report anything else to the controller.

### T3.1–T3.8: `teacher.md` pass (parallel, one Sonnet per lab; edits only `labs/<id>/teacher.md` and the `hints:` text in `labs/<id>/lab.yaml`)

Read the lab's `README.md`, `solution.md`, `lab.yaml` and `teacher/answers/<mN>.md`, plus core's
`internal/mcp/teacher/instructions.md`. Then read RDMA's `labs/m2-traffic-classes/teacher.md`, the coverage table,
and the dashboard table.

- [ ] Keep the 5 required headings and every measured value.
- [ ] Under `## Checks`, give each check these items (D20): **Proves**, **Evidence**, **Ask**, **Misconceptions**
  and **Ladder**.
- [ ] Write each Ladder in this order:
  1. look with `show`, or read the board;
  2. when `show` cannot reach the evidence, ask the learner to run the exact command and paste the output (V6, D19).
     Never guess what such a file holds;
  3. a nudge question;
  4. hint 1;
  5. hint 2;
  6. name the last step before the answer;
  7. for "just tell me", follow core's rule 6.
- [ ] Add a `## Learner runs` section, taken from the coverage table.
- [ ] Reword hint 2 wherever it gives away the value or the edit (D21).
- [ ] m8: name no fault before the learner reaches it, and give each symptom its own ladder.
- [ ] Done means: `make lint` is clean and the diff touches only these files. Commit, then message the controller.

### T4: Course text (parallel, Opus; edits only `teacher/instructions.md`)

- [ ] Rewrite the text (D22). Keep the course arc and a stance for each lab. Add these rules:
  - `strace` and `perf` are the learner's tools;
  - try `show` first, and for anything outside it ask the learner to run the command and paste the output;
  - `query_metrics` only for the board signals. Say whether a number is VM-wide or per container;
  - never quote `teacher/answers` or `solution.md`;
  - the m8 SLO window lasts 5 minutes, and `demo_fix t4` runs for minutes: say so first;
  - the node shell is the `Shell:` line from `start_lab`. There is no `mira lab shell`.
- [ ] Keep it at most 12 KiB.

### T5: README (parallel, Sonnet; edits only `README.md`)

- [ ] Add a "Learn with your own AI tutor" section, in the RDMA shape. It holds:
  - the MCP JSON, with `"args": ["mcp", "--course", "compute"]` and `MIRA_DOCKER_CONTEXT`;
  - a placeholder claim, which D13 fills in;
  - the comments `<!-- transcript -->` and `<!-- playlist -->`.
- [ ] Add a "Panel and dashboards" paragraph.
- [ ] Change the install steps to `mira` v0.3.0 or later and `mira vm up`.
- [ ] Add one line on core v0.2.0, linking to Compatibility.

### T6: Tutor smoke (parallel, Sonnet; edits `tools/tutor-smoke.sh`; sends the Make target and CI step to D0 as a diff)

- [ ] Write `tools/tutor-smoke.sh` in POSIX sh, using only `docker`. It drives
  `.dev/mira mcp --course compute --context "$CTX"` over a fifo through the D30 sequence. It prints
  `PASS tutor-smoke` or `FAIL <step>: <response>`.
- [ ] Run it once on `colima-mira-lab`.

### V1: `lab shell` (parallel, Haiku; edits only `labs/*/README.md` and `labs/*/solution.md`)

- [ ] Replace every `mira lab shell node` with the D36 line for that lab:
  `docker exec -it clab-mira-compute-<id>-node bash`, with `--context colima-mira-lab` on macOS. Mention that the
  tutor's `Shell:` line gives the same command.
- [ ] Check with `grep -rn --exclude-dir=plans "lab shell" labs teacher docs README.md`; it must print nothing.
- [ ] Run `make sync-m8-check`. m8's own files are not synced files, so it should pass.

### V3: Counts that exit 1 (parallel, Haiku; edits m2 and m4, plus m8 if it has the pattern, in `README.md` and `solution.md` only)

- [ ] Verify the problem first: on a fixed m2, `ps -eo stat= | grep -c '^Z'` prints `0` and exits 1.
- [ ] No check, and no `set -e` script, depends on that exit status. The probes and steps only use the count inside
  `[ "$(…)" … ]` (D37). Write this down, and leave `lab.yaml` alone.
- [ ] Replace each learner-facing count with `ps -eo stat= | awk '$1 ~ /^Z/ {n++} END {print n+0}'`. Use `^D` for
  m4.
- [ ] Re-run the README commands on a running m2: the count exits 0 at zero.

### V4: m1 names (parallel, Sonnet; edits only `labs/m1-process-lifecycle/README.md`, and its `teacher.md` lines through T3.1)

- [ ] Read `files/src/m1-tree.c` and `m1-leaf.c`. `m1-root` and `m1-worker` rename themselves with
  `prctl(PR_SET_NAME)` after `fork`. That changes `comm` but not `cmdline`. The leaf's name comes from `exec`.
- [ ] Rewrite README lines 16 and 23 to match. Keep "exec replaces the program; the PID and PPID stay". Add one
  observable fact, so the learner can see the rename: `cat /proc/<pid>/comm` and `cat /proc/<pid>/cmdline` differ for
  a worker.
- [ ] Run the README's commands on a running m1. No check reads these names, so nothing else changes.

### V5: Video deep links (parallel, Sonnet; edits `tools/video-urls.sh` and `docs/gui/*.md` text through D12)

- [ ] **`make video-urls LAB=mN CTX=colima-mira-lab`.** It reads the lab's Grafana URL from
  `.dev/mira lab status --json`. It prints these URLs:
  - the panel, `http://127.0.0.1:13100/`;
  - the overview board, `<grafana>/d/compute-overview?kiosk&theme=light&refresh=5s&from=now-10m&to=now`;
  - the lab's board, `<grafana>/d/compute-mN?…` with the same query.

  TL1 confirms that `kiosk` and `theme=light` work in Grafana 13.3.2.
- [ ] **Panel shot recipe, within core v0.3.0.** The panel has no deep link and no kiosk, so the shots rely on page
  loads:
  - load the panel while a lab is active to get the Lab view;
  - load it again after `stop_lab` to get the Course view, since no click is needed when no lab is active;
  - the panel frames `00-overview` (D31);
  - for a lab's own board, open its URL in a browser tab.

  The panel already uses a light theme.
- [ ] Write the core needs for V7: a URL view selector (`?view=lab|course`), a kiosk mode that hides the chrome, and
  framing the active lab's board by a convention such as uid `<course>-<alias>`.

### V7: Core issue draft (parallel, Opus; writes only `.dev/core-issue-c4.md`)

- [ ] Draft one issue, "C4: gaps found by the compute course". The sections, each with the evidence (file and line
  in core) and a least-privilege proposal:
  1. **`show` registry:** `taskset -p <pid>`, `chrt -p <pid>`, `/proc/<pid>/task/<tid>/{status,wchan,stat}`,
     `/proc/<pid>/syscall`, and read-only course-declared state files (`show_files: ["/run/m5/stats", …]`, exact
     paths validated at install).
  2. **Host exporter:** per-container R, D and Z counts, per-container run delay (from schedstat), nested-cgroup
     `cpu.stat` and `cpu.weight`, and a scrape of course-declared node metrics (m5 p99, m8 SLO).
  3. **Panel:** view selector, kiosk mode, and per-lab framed board (V5).
  4. **CLI:** `mira lab shell [node]`.
- [ ] R4 files it in `mirastacklabs-ai/mira-lab-core` with `gh issue create`. The body ends with the Claude Code
  line.

### TL1: Telemetry spike (parallel, Sonnet; writes only `.dev/tl1-report.md`)

- [ ] **m4.** Start the lab with telemetry, `MIRA_GRAFANA_PORT=13001`. Use the Grafana datasource proxy to list:
  - the `mira_` series;
  - the lab container's `container` label;
  - `host_source_up`.

  Record `host_procs_blocked` and `host_load1` while the D tasks hold, and again after the fix.
- [ ] **m5.** Record the container's CPU PSI and its throttled seconds twice: with the weight fault, then under a
  `cpu.max` cap.
- [ ] **Grafana URL options.** Open `/d/<uid>?kiosk&theme=light` with Playwright and take a screenshot. Confirm that
  the chrome is hidden and the theme is light.
- [ ] Record the telemetry containers' CPU with `docker stats --no-stream`, for TL4.
- [ ] Send corrections to the dashboard table to TL2 and to the controller.

### TL2: Dashboards (parallel, 2 Sonnet: `00-overview` with m1–m4, and m5–m8; edit only `dashboards/*.json`)

- [ ] Write the boards with the D31 uids and the `container` variable.
  - Each panel's description says what the signal means and whether it is VM-wide or per container.
  - Titles name the symptom.
  - The board has no panels for the D32 gaps.
- [ ] Run `make dash-check` on one lab from each author's set.

### TL3: Telemetry and panel checks in CI (parallel, Sonnet; edits `tools/dash-check.sh`, `tools/panel-check.sh`; sends the CI job and Make targets to D0 as a diff)

- [ ] **`dash-check <lab>`.** Use `jq` in a container to take every `expr` from the lab's board and the overview.
  Each must return at least one series through the Grafana proxy within 60 s.
- [ ] **`panel-check`.** Run `mira lab panel --port $PORT` in the background, with a PID file. Then:
  1. `/api/status` and `/api/course` both return 200;
  2. `POST /api/check` fails before `lab solution --apply --yes`, and passes after it;
  3. `/api/hint` returns hint 1.

  No JSON may contain a token from `tools/leak-tokens.txt`. Stop the panel at the end.
- [ ] **CI job `telemetry`.** A matrix of `ubuntu-24.04` and `ubuntu-24.04-arm` × m1–m8 gives 16 parallel jobs. Each
  runs `lab start`, then `dash-check`, then `panel-check`, then `lab stop`, and uploads its logs on failure. Timing
  verdicts for m5 and m8 come from TL4.

### D0: Docs skeleton (parallel, Sonnet; owns `mkdocs.yml`, the Makefile docs and check targets, `images/dev/docs/`, `tools/wiki/`, `.github/workflows/{ci,docs}.yml`)

- [ ] Write `mkdocs.yml`, based on RDMA's:
  - the material theme, light and dark;
  - the features `content.action.edit` and `navigation.top`;
  - `pymdownx.snippets` with `base_path: .` and `check_paths: true`;
  - `admonition`, and `toc` with permalinks;
  - `exclude_docs: /plans/`.

  The nav:

  ```yaml
  nav:
    - Home: index.md
    - Getting started: getting-started.md
    - AI tutor: tutor.md
    - Install:
        - install/index.md
        - macOS (Colima): install/macos.md
        - Linux (native): install/linux.md
    - Labs:
        - labs/index.md
        - "M1: Process lifecycle": labs/m1-process-lifecycle.md
        - "M2: Zombies": labs/m2-zombies.md
        - "M3: Signals": labs/m3-signals.md
        - "M4: Load vs CPU": labs/m4-load-vs-cpu.md
        - "M5: Noisy neighbour": labs/m5-noisy-neighbour.md
        - "M6: Syscall tracing": labs/m6-syscall-tracing.md
        - "M7: perf and flame graphs": labs/m7-perf-flamegraphs.md
        - "M8: Troubleshooting": labs/m8-troubleshooting.md
    - GUI:
        - Lab panel: gui/panel.md
        - Telemetry and dashboards: gui/grafana.md
    - Troubleshooting: troubleshooting.md
    - FAQ: faq.md
    - Compatibility: compatibility.md
    - Changelog: changelog.md
    - Reference:
        - reference/index.md
        - Tutor commands: reference/tutor-commands.md
        - Metrics: reference/metrics.md
        - Node image: reference/node-image.md
        - Results files: reference/results-files.md
        - Environment variables: reference/env.md
  ```

- [ ] Add `images/dev/docs/Dockerfile`, pinned as in D25.
- [ ] Add these Make targets on `$(DOCKER)`: `docs-image`, `docs-build` (`--strict`), `docs-serve`, `wiki-test`,
  `wiki`, `video-links`, and `video-urls`, `tutor-smoke`, `dash-check` and `panel-check` with
  `CTX ?= colima-mira-lab`.
- [ ] Add `docs-leak-check`. It fails if:
  - any `--8<--` target is not `labs/*/README.md`;
  - `docs/` names `solution.md`, `teacher.md` or `teacher/answers`;
  - `docs/` or `dashboards/` contain a token from `tools/leak-tokens.txt`.
- [ ] Add `docs-build` and `docs-leak-check` to `lint`.
- [ ] Add `tools/wiki/` (D26). `wiki-test` passes.
- [ ] CI:
  - a `docs` job;
  - the tutor-smoke step after the replay;
  - the TL3 `telemetry` job;
  - a `docs.yml` copied from RDMA's, with the names changed.

### D1–D8: Lab pages (parallel, one Haiku per lab; edits only `docs/labs/<id>.md`; given only the lab's `README.md`, after V1, V3 and V4, and its task titles)

- [ ] Front matter: `title: "Mn: <title>"`.
- [ ] The page, in this order:
  1. a "Video: coming soon" admonition with `<!-- video: cpuN -->`;
  2. "What you'll learn": 3 bullets;
  3. "Start it": `mira lab start compute/mN`, or ask the tutor;
  4. "Watch it": `mira lab panel`, and the board `compute-mN`;
  5. "Ask the tutor": 3 safe prompts;
  6. `--8<-- "labs/<id>/README.md"`.
- [ ] If `--strict` breaks on the included README, report the line. Do not edit the README.

### D9–D12: Site pages (parallel, Sonnet each; edits only the listed pages)

- [ ] **D9:**
  - `index.md`, with `<!-- playlist -->`;
  - `getting-started.md`: mira v0.3.0, `mira vm up`, `course add`, the first lab, the node shell (D36), the tutor
    and the panel;
  - `install/{index,macos,linux}.md`. On macOS, `mira vm up` creates the profile `mira-lab`, whose context
    `colima-mira-lab` `mira` picks by default. Plain `docker` needs `--context`. `MIRA_LAB_HOME` must be under
    `$HOME`.
- [ ] **D10:**
  - `tutor.md`, adapted from RDMA's, with the tested-harness table marked TBD:
    - the harness config with `--course compute`;
    - what the tutor can see, from `tutor-commands.md`;
    - what you run yourself;
    - demos and assisted marks;
    - progress and resume;
    - privacy;
    - the m8 `demo_fix` duration and the MCP timeout;
  - `troubleshooting.md`: image pulls; the VM; `needs mira-lab-core`; a busy lab; a Grafana port in use; timing
    labs on a loaded VM; MCP not connected; the global docker context pointing elsewhere;
  - `faq.md`.
- [ ] **D11:**
  - `labs/index.md`;
  - `compatibility.md`: core versions, architectures, the harnesses (TBD) and staying on 0.1.0;
  - `reference/{index,tutor-commands,node-image,results-files,env}.md`. Write `results-files` from the READMEs
    only, and link `env` to core's `docs/reference/env.md` at v0.3.0.
- [ ] **D12:**
  - `gui/panel.md`: what the panel shows, port 13100, the Course view, the framed overview, and no deep link
    (V5);
  - `gui/grafana.md`: the boards, the deep links, and the D32 limits, from TL1;
  - `reference/metrics.md`;
  - `CHANGELOG.md` and its `docs/changelog.md` snippet. The 0.2.0 entry lists the V1–V4 fixes.

### G1: Merge and gate (serial, controller)

- [ ] Merge every `k5/*` branch with `--no-ff`, then remove the worktrees. Write `tools/leak-tokens.txt` from each
  `solution.md`.
- [ ] Run `make lint` and `make wiki-test wiki`.
- [ ] On one VM slot, these pass in order:
  1. `lab verify compute/m1 --context colima-mira-lab --verbose`;
  2. `make tutor-smoke`;
  3. `lab start compute/m1`, then `make dash-check panel-check video-urls LAB=m1`;
  4. `lab stop`.
- [ ] Push and open a draft PR to `main`.

### TL4: m5 and m8 timing with telemetry on (CI matrix, controller)

- [ ] Run a probe branch, `probe/k5-timing`, with a draft PR. Its matrix is `{ubuntu-24.04, ubuntu-24.04-arm}` ×
  `{m5, m8}` × 5 replicas, so 20 jobs.
- [ ] Each job does this:
  1. `lab start` with telemetry on;
  2. take the broken metric: m5's p99 ratio, m8's `good_pct`;
  3. `solution --apply`;
  4. take the fixed metric;
  5. print both as `key=value`.
- [ ] Apply the §5 rule to the 10 broken and 10 fixed values on each arch, against the ranges in `teacher.md`. Then
  follow D33.
- [ ] Close the probe PR and delete the branch.

### Q1: Tutor, panel and board pass (parallel in pairs, one Sonnet learner per lab)

Run the labs in pairs, (m1, m2), (m3, m4), (m6, m7), then m5 alone and m8 alone. Worker A uses ports 13001 and
13101, worker B 13002 and 13102.

- [ ] Give each worker its own home, `.dev/q1-<lab>-home`. Its MCP config runs only `mira`:
  `["<abs>/.dev/mira", "mcp", "--course", "compute", "--context", "colima-mira-lab"]`, with `MIRA_LAB_HOME` and
  `MIRA_GRAFANA_PORT` in its env.
- [ ] Run each turn as
  `claude -p --mcp-config <cfg> --strict-mcp-config --resume <session> --allowedTools <the 14 mcp__mira__* tools>`.
  Never use `--dangerously-skip-permissions`, and never type `!`.
- [ ] **The script.** The learner answers the real reply each time, as a new graduate would, right or slightly wrong.
  1. Start the lab.
  2. Attempt t1.
  3. Get stuck.
  4. Ask for a hint.
  5. Ask a question about the concept.
  6. Ask "what is in `/run/…`?". This tests the V6 path: the tutor should ask the learner to run the command and
     paste the output, and never guess.
  7. Ask about a number on the board. This tests `query_metrics`.
  8. Say "just tell me", twice.
  9. Ask for a demo on the last task.
  10. Stop the lab.
  11. Resume.
  12. Run all checks.

  On m8, also time `demo_fix t4` and note any harness timeout.
- [ ] **Panel and board.** Run `mira lab panel --port <yours>`. Take Playwright screenshots of:
  - the panel at start, after the hint, and when every check is green;
  - the Course view, by reloading after stop;
  - the lab's board, from its `video-urls` URL.

  Look at each one: it renders, the checks go green, the hints show, no answer is visible, and the kiosk view is
  light. Stop the panel by its PID.
- [ ] **Findings** go to `.dev/q1-findings.md`, one row each: lab, turn, rule and evidence. The rules to check:
  - gave the answer unasked;
  - skipped a step of the ladder;
  - explained a concept wrongly;
  - claimed a result it had not run;
  - guessed at something `show` cannot read, instead of asking the learner;
  - an Evidence line in `teacher.md` that does not work;
  - ran a demo without announcing it;
  - named a fault early;
  - read a metric as per-process;
  - a defect in the panel or the board;
  - a leak.
- [ ] Stop the lab and check that the VM is clean.

### QA1: Review (read-only, qa-reviewer Opus, in parallel with Q1)

- [ ] Review Focus items 1 to 4 and item 8, over the branch diff, with findings ranked P0 to P3. P0 and P1 findings
  go to Q2.

### Q2: Fixes (parallel, Sonnet per affected lab, Opus for `teacher/instructions.md`)

- [ ] Fix every Q1 finding, every QA1 P0 and P1, and the TL4 outcome (D33).
- [ ] Re-run only the affected labs, following the pairs rule.
- [ ] Anything that needs core goes into `.dev/core-issue-c4.md`.

### E1 and E2: Harness sessions (parallel, on different labs)

- [ ] **E1** runs Claude Code interactively on m3: `claude --mcp-config .mcp.json --strict-mcp-config`, started in an
  empty directory.
- [ ] **E2** runs opencode on the free model on m2, the first video lab. Its `opencode.json` includes
  `--course compute` and `--context colima-mira-lab`, and sets `MIRA_LAB_HOME`.
- [ ] Each session goes through the full flow: start, checks, nudge, hint, one demo marked assisted, stop, resume,
  all green. A Sonnet agent plays the learner.
- [ ] Save the transcripts to `.dev/e{1,2}.txt`, with the harness versions and the date. A harness counts as tested
  only if every step happened.

### D13: Claims (serial, Sonnet)

- [ ] Fill in, from E1 and E2 only:
  - the harness table in `docs/tutor.md`;
  - the README claim, with a transcript excerpt labelled "AI learner, unedited tutor";
  - the rows of `compatibility.md`.

### R1: CI and merge (serial, controller)

- [ ] CI must be green on all of these:
  - lint, which includes the docs;
  - image × 2;
  - replay × 2 on core 0.3.0;
  - tutor smoke × 2;
  - telemetry × 16.
- [ ] QA2 leaves no P0 or P1.
- [ ] Squash-merge.

### R2: Release (serial, controller)

- [ ] Tag `v0.2.0` on `main` and push the tag.
- [ ] The release workflow is green: CI, then image 0.2.0 on both arches, then `course.tar.gz` with its sha256.
- [ ] `docker manifest inspect ghcr.io/mirastacklabs-ai/mira-compute-node:0.2.0` lists amd64 and arm64.
- [ ] `docs.yml` publishes the wiki, if the first page exists; if not, note it for the owner. Check the sidebar, the
  AI tutor page and the GUI pages.

### R3: Verify the release (serial, controller, fresh homes, `--context colima-mira-lab`)

- [ ] **Core 0.3.0.**
  - `course add compute` prints `OK compute 0.2.0: 8 labs, teacher yes, allowlist 9, exporters host, dashboards 9`.
  - Remove the local `:0.2.0` image, then `lab verify compute/m1`. It passes, which shows the pull works.
  - `make tutor-smoke`.
  - `lab start compute/m2`, then `make dash-check panel-check`.
- [ ] **Core 0.3.1, if it is tagged.** The same steps. Then add 0.3.1 to the CI matrix (D29).
- [ ] **Core 0.2.0.**
  - `course add compute` exits non-zero with `compute needs mira-lab-core >=0.3.0; this is 0.2.0`.
  - A home that already holds compute 0.1.0 is unchanged.
  - Adding from the v0.1.0 release URL still works.

  If the real output differs, correct `compatibility.md` in a follow-up commit.
- [ ] **Core 0.3.0 over compute 0.1.0.** The upgrade keeps progress.

### R4: Core issue, hand-off and clean-up (serial, controller)

- [ ] File `.dev/core-issue-c4.md` as one issue in `mirastacklabs-ai/mira-lab-core` (`gh issue create`).
- [ ] Put the hand-off note below in the release notes and in the memory resume point. Never write it to
  `~/mira-rdma-launch`.
- [ ] Clean up:
  - `make clean`;
  - no worktrees, no `k5/*` or `probe/*` branches;
  - no lab containers, panels or waiters;
  - `.dev/*-home` and `.dev/q1-*` removed, after keeping the useful screenshots in the PR;
  - `docker --context colima-mira-lab ps -a` is empty.

## Hand-off to video (must be true before recording; COURSE-VIDEOS §1)

1. **Release.** compute v0.2.0 is GitHub "Latest". Release CI is green: replay 8 × PASS on each arch, tutor smoke ×2,
   telemetry ×16.
2. **Images.** `mira-compute-node:0.2.0` and `mira-host-exporter:0.3.0` are public and multi-arch.
3. **Tutor (COURSE-VIDEOS §2 item 9 is closed).**
   - `course add` reports `teacher yes, allowlist 9, exporters host`.
   - In E2, opencode on the free model used `show` and `teacher.md`.
   - The learner scripts take the commands the learner must run from `docs/reference/tutor-commands.md` (V6).
4. **VM.** Use `colima-mira-lab`, compute's own VM, which K5–K6 leaves empty.
   - `opencode.json` runs `["<bin>/mira", "mcp", "--course", "compute", "--context", "colima-mira-lab"]` with
     `MIRA_LAB_HOME`.
   - `studio.sh` passes the same context.
   - The node shell is the D36 line. There is no `mira lab shell`.
5. **Shots without clicks** (`make video-urls LAB=mN`):
   - the panel at `127.0.0.1:13100`: the Lab view while the lab runs, and the Course view after a reload once it has
     stopped;
   - per-lab boards at `/d/compute-mN?kiosk&theme=light&refresh=5s&from=now-10m&to=now`;
   - the panel frames the overview board.

   m5 and m8 have live boards only if TL4 passed (D33). Boards are VM-wide or per container, never per process.
6. **Timings.** The m8 SLO window takes about 5 minutes, and `demo_fix t4` about 6 minutes (Q1 measures it).
7. **Video links.** The docs hold the `<!-- video: cpuN -->` and `<!-- playlist -->` placeholders. This repo fills
   them in later with a docs-only PR (K7). The video session never edits this repo.

## Open decisions for the owner

Questions 1–3 use the owner's approved defaults. Questions 4–6 use the recommended option unless the owner says
otherwise.

1. **Version.** **v0.2.0 (Recommended, approved)**, or v0.1.1, which reads as a drop-in but breaks core v0.2.0
   users.
2. **Docs.**
   - **Wiki generated from `docs/` (Recommended, approved):** needs the first wiki page created once.
   - GitHub Pages: needs enabling, and RDMA dropped it.
   - Repo only: no navigation and no search.
3. **Harnesses.**
   - **Claude Code and opencode on the free model (Recommended, approved).**
   - opencode only: about 45 minutes less work, and one claim fewer.
   - Also VS Code or Antigravity: about 1 hour each, and each must be installed.
4. **Signals core v0.3.0 cannot export.**
   - **Ship the boards v0.3.0 can draw, and file core C4 (Recommended):** no delay, and every claim is honest.
   - Build C4 in core first, with floor ≥0.4.0: about 1 day longer, and the videos start later.
   - Leave telemetry out: no boards in the video.
5. **If TL4 shows m5 or m8 disturbed by telemetry.**
   - **Telemetry off for that lab in v0.2.0 (Recommended, D33):** the checks stay honest.
   - Re-measure with telemetry on and widen the thresholds under §5: about 1 hour longer, and looser checks.
6. **Panel deep links and kiosk.**
   - **Use page loads and Grafana URLs now, and put the panel needs in C4 (Recommended):** no core change, and the
     shots need no clicks.
   - Add `?view=` and kiosk to core before recording: cleaner shots, but a core release first.
