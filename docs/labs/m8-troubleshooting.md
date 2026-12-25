---
title: "M8: Troubleshooting"
---

!!! info "Video: coming soon"
    <!-- video: cpu8 -->
    A video walk-through of this lab will be linked here.

## What you'll learn

- Triage from a vague ticket, resource by resource.
- Treating one symptom report as possibly several causes.
- Holding a service level and writing up an incident.

## Start it

```sh
mira lab start compute/m8
```

Or ask the [AI tutor](../tutor.md) to start it. Then open a shell on the node:

```sh
docker --context colima-mira-lab exec -it clab-mira-compute-m8-troubleshooting-node bash   # macOS
docker exec -it clab-mira-compute-m8-troubleshooting-node bash                             # Linux
```

## Watch it

```sh
mira lab panel
```

The [panel](../gui/panel.md) shows the tasks, checks and hints. If the lab runs with telemetry, its dashboard is
`compute-m8` in Grafana (see [Telemetry and dashboards](../gui/grafana.md)).

## Ask the tutor

- "Start M8 and play the person who filed the ticket."
- "Ask me what I would look at first, and why."
- "Run the checks and tell me which parts still fail."

---

--8<-- "labs/m8-troubleshooting/README.md"
