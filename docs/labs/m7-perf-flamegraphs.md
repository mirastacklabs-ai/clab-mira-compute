---
title: "M7: perf and flame graphs"
---

!!! info "Video: coming soon"
    <!-- video: cpu7 -->
    A video walk-through of this lab will be linked here.

## What you'll learn

- Sampling a running program with `perf`.
- Self time against time in children, and reading a flame graph.
- Proving a speedup with a measurement and an unchanged result.

## Start it

```sh
mira lab start compute/m7
```

Or ask the [AI tutor](../tutor.md) to start it. Then open a shell on the node:

```sh
docker --context colima-mira-lab exec -it clab-mira-compute-m7-perf-flamegraphs-node bash   # macOS
docker exec -it clab-mira-compute-m7-perf-flamegraphs-node bash                             # Linux
```

## Watch it

```sh
mira lab panel
```

The [panel](../gui/panel.md) shows the tasks, checks and hints. If the lab runs with telemetry, its dashboard is
`compute-m7` in Grafana (see [Telemetry and dashboards](../gui/grafana.md)).

## Ask the tutor

- "Start M7 and tell me how to measure the indexer."
- "Ask me what a wide box in a flame graph means."
- "I will paste part of my `perf report`. Ask me what I see."

---

--8<-- "labs/m7-perf-flamegraphs/README.md"
