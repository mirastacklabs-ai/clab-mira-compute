# Environment variables

The ones you are most likely to need:

| Name | Default | Meaning |
|---|---|---|
| `MIRA_LAB_HOME` | `~/.mira-lab` | Where courses, progress and lab state are kept. On macOS it must be under `$HOME`. |
| `MIRA_DOCKER_CONTEXT` | on macOS `colima-mira-lab` if it exists, else `colima-mira`; on Linux the current context | The docker context the labs run in. `--context` wins. |
| `MIRA_GRAFANA_PORT` | per docker context (13010 for `colima-mira-lab`) | Host port of the lab's Grafana. |
| `NO_COLOR` | unset | Any value turns colored output off. |

The full list is in core's
[environment reference](https://github.com/mirastacklabs-ai/mira-lab-core/blob/v0.3.0/docs/reference/env.md).
