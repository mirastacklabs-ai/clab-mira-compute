---
title: "M2: Zombies"
---

!!! info "Video: coming soon"
    <!-- video: cpu2 -->
    A video walk-through of this lab will be linked here.

## What you'll learn

- What a zombie is, and what it does and does not use.
- How `wait` and `SIGCHLD` connect a parent to its children.
- Orphans, and the job of PID 1.

## Start it

```sh
mira lab start compute/m2
```

Or ask the [AI tutor](../tutor.md) to start it. Then open a shell on the node:

```sh
docker --context colima-mira-lab exec -it clab-mira-compute-m2-zombies-node bash   # macOS
docker exec -it clab-mira-compute-m2-zombies-node bash                             # Linux
```

## Watch it

```sh
mira lab panel
```

The [panel](../gui/panel.md) shows the tasks, checks and hints. If the lab runs with telemetry, its dashboard is
`compute-m2` in Grafana (see [Telemetry and dashboards](../gui/grafana.md)).

## Ask the tutor

- "Start M2 and tell me what I am looking for."
- "I see processes in state `Z`. Ask me what that means before you explain."
- "Give me a hint for the check that is failing."

---

--8<-- "labs/m2-zombies/README.md"
