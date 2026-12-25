---
title: "M4: Load vs CPU"
---

!!! info "Video: coming soon"
    <!-- video: cpu4 -->
    A video walk-through of this lab will be linked here.

## What you'll learn

- What the load average counts, and why it is not CPU %.
- Task states, and what `wchan` tells you.
- Which signals a sleeping task answers to.

## Start it

```sh
mira lab start compute/m4
```

Or ask the [AI tutor](../tutor.md) to start it. Then open a shell on the node:

```sh
docker --context colima-mira-lab exec -it clab-mira-compute-m4-load-vs-cpu-node bash   # macOS
docker exec -it clab-mira-compute-m4-load-vs-cpu-node bash                             # Linux
```

## Watch it

```sh
mira lab panel
```

The [panel](../gui/panel.md) shows the tasks, checks and hints. If the lab runs with telemetry, its dashboard is
`compute-m4` in Grafana (see [Telemetry and dashboards](../gui/grafana.md)).

## Ask the tutor

- "Start M4 and help me compare the load with the CPU use."
- "Ask me what I expect the load average to count."
- "Run the checks and tell me where I stand."

---

--8<-- "labs/m4-load-vs-cpu/README.md"
