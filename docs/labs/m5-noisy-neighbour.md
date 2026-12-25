---
title: "M5: Noisy neighbour"
---

!!! info "Video: coming soon"
    <!-- video: cpu5 -->
    A video walk-through of this lab will be linked here.

## What you'll learn

- How the scheduler shares one CPU between tasks.
- cgroup v2 `cpu.weight` and `cpu.max`, and scheduling policies.
- Measuring a latency target before and after a change.

## Start it

```sh
mira lab start compute/m5
```

Or ask the [AI tutor](../tutor.md) to start it. Then open a shell on the node:

```sh
docker --context colima-mira-lab exec -it clab-mira-compute-m5-noisy-neighbour-node bash   # macOS
docker exec -it clab-mira-compute-m5-noisy-neighbour-node bash                             # Linux
```

## Watch it

```sh
mira lab panel
```

The [panel](../gui/panel.md) shows the tasks, checks and hints. If the lab runs with telemetry, its dashboard is
`compute-m5` in Grafana (see [Telemetry and dashboards](../gui/grafana.md)).

## Ask the tutor

- "Start M5 and tell me how the latency is measured."
- "Explain the difference between a CPU share and a CPU cap, then quiz me."
- "I made a change. Help me decide whether it worked."

---

--8<-- "labs/m5-noisy-neighbour/README.md"
