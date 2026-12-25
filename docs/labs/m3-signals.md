---
title: "M3: Signals"
---

!!! info "Video: coming soon"
    <!-- video: cpu3 -->
    A video walk-through of this lab will be linked here.

## What you'll learn

- Default, ignored and handled signals.
- Reading the signal masks in `/proc/<pid>/status`.
- What a graceful shutdown is, and why `SIGKILL` is not one.

## Start it

```sh
mira lab start compute/m3
```

Or ask the [AI tutor](../tutor.md) to start it. Then open a shell on the node:

```sh
docker --context colima-mira-lab exec -it clab-mira-compute-m3-signals-node bash   # macOS
docker exec -it clab-mira-compute-m3-signals-node bash                             # Linux
```

## Watch it

```sh
mira lab panel
```

The [panel](../gui/panel.md) shows the tasks, checks and hints. If the lab runs with telemetry, its dashboard is
`compute-m3` in Grafana (see [Telemetry and dashboards](../gui/grafana.md)).

## Ask the tutor

- "Start M3 and tell me what the service should do."
- "Quiz me on reading a signal mask."
- "I am stuck on task 1. Give me one hint."

---

--8<-- "labs/m3-signals/README.md"
