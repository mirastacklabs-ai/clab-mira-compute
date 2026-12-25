---
title: "M6: Syscall tracing"
---

!!! info "Video: coming soon"
    <!-- video: cpu6 -->
    A video walk-through of this lab will be linked here.

## What you'll learn

- What a system call is, and how to read a line of `strace`.
- Following threads, and what a thread waiting for a lock looks like.
- Finding what a silent program waits for, and what tracing costs.

## Start it

```sh
mira lab start compute/m6
```

Or ask the [AI tutor](../tutor.md) to start it. Then open a shell on the node:

```sh
docker --context colima-mira-lab exec -it clab-mira-compute-m6-syscall-tracing-node bash   # macOS
docker exec -it clab-mira-compute-m6-syscall-tracing-node bash                             # Linux
```

## Watch it

```sh
mira lab panel
```

The [panel](../gui/panel.md) shows the tasks, checks and hints. If the lab runs with telemetry, its dashboard is
`compute-m6` in Grafana (see [Telemetry and dashboards](../gui/grafana.md)).

## Ask the tutor

- "Start M6 and tell me which programs are in trouble."
- "I will paste a line of `strace`. Ask me to explain it."
- "Give me a hint for the first failing check."

---

--8<-- "labs/m6-syscall-tracing/README.md"
