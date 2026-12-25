---
title: "M1: Process lifecycle"
---

!!! info "Video: coming soon"
    <!-- video: cpu1 -->
    A video walk-through of this lab will be linked here.

## What you'll learn

- How a process is created, runs a program, exits and is collected.
- Reading parents, children and state from `ps`, `pstree` and `/proc`.
- What a parent learns when its child ends.

## Start it

```sh
mira lab start compute/m1
```

Or ask the [AI tutor](../tutor.md) to start it. Then open a shell on the node:

```sh
docker --context colima-mira-lab exec -it clab-mira-compute-m1-process-lifecycle-node bash   # macOS
docker exec -it clab-mira-compute-m1-process-lifecycle-node bash                             # Linux
```

## Watch it

```sh
mira lab panel
```

The [panel](../gui/panel.md) shows the tasks, checks and hints. If the lab runs with telemetry, its dashboard is
`compute-m1` in Grafana (see [Telemetry and dashboards](../gui/grafana.md)).

## Ask the tutor

- "Start M1 and tell me what the first task asks for."
- "Ask me a question to check that I understand `fork` and `exec`."
- "Run the checks and explain what the failing one looks at."

---

--8<-- "labs/m1-process-lifecycle/README.md"
