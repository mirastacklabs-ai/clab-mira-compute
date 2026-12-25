# Troubleshooting

Start with `mira doctor` on Linux, or `mira vm status` on macOS. Then find your symptom below.

## The course and the lab

**`compute needs mira-lab-core >=0.3.0; this is 0.2.0`.** Your `mira` is too old. Install v0.3.0 or later
([Getting started](getting-started.md#1-install-mira)), or stay on compute 0.1.0
([Compatibility](compatibility.md#staying-on-compute-010)).

**`lab ... is already active in this docker context`.** One lab runs per docker context. `mira lab status` shows
which; `mira lab stop` destroys it. If the stop fails, `mira lab stop --force` clears the state.

**Image pulls fail or hang.** The first start pulls the node image from `ghcr.io`, and the telemetry images when
telemetry is on. Check that the lab host has network access and DNS, then start again.
`mira lab start <lab> --no-telemetry` avoids the telemetry pulls.

## The VM and the docker context

**`mira` cannot reach Docker (macOS).** Run `mira vm status`, then `mira vm up`. `docker context ls` must list
`colima-mira-lab`.

**`docker exec` says there is no such container.** Plain `docker` uses your global context, which may point somewhere
else. Pass it: `docker --context colima-mira-lab ...`. Also check that the lab is running (`mira lab status`).

**The VM is too small.** `mira vm up` never stops a running VM. Stop your lab, run `mira vm down`, then `mira vm up`.

## Telemetry and ports

**Grafana does not open.** `mira lab start` prints its URL. On `colima-mira-lab` the port is 13010. If another program
holds the port, free it or set `MIRA_GRAFANA_PORT`.

**Dashboards are empty.** The first samples take a few seconds. A lab started with `--no-telemetry` has none.

**The panel port is in use.** `mira lab panel --port 13200`.

## Checks

**A latency or service-level check in M5 or M8 keeps failing after a fix you believe in.** These measure waiting for a
CPU, so a loaded machine can disturb them. Stop other heavy work, including a second lab, wait for the window to
refresh, and run `mira lab check` again. In M8 the service level covers the last five minutes, and the lab's own
telemetry containers can disturb it: stop the lab and start it with
`mira lab start compute/m8 --no-telemetry` (a new start loses your work on the node).

## The AI tutor

**The assistant has no `mira` tools.** Check that the harness loaded your MCP configuration, that `mira` is on the
`PATH` the harness sees (or give its full path), and that `args` holds `["mcp", "--course", "compute"]`. Restart the
harness after a change.

**The tutor asks to be restarted.** It serves one course, chosen when it starts. Restart the harness after you add or
switch courses.

**The tutor does not see your lab.** It may use another docker context or `MIRA_LAB_HOME` than your shell. Set both in
the MCP configuration.

**A demonstration times out.** See [long demonstrations](tutor.md#long-demonstrations-m8).

## Still stuck

Open an issue with the output of `mira version`, `mira doctor` (Linux) or `mira vm status` (macOS):
<https://github.com/mirastacklabs-ai/clab-mira-compute/issues>.
