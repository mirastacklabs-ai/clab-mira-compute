# Lab panel

`mira lab panel` serves a local web page next to your lab: the tasks and their checks, progressive hints, the course
map and a live dashboard.

```sh
mira lab panel                 # serves 127.0.0.1:13100 and opens the browser
mira lab panel --port 13200    # another port
mira lab panel --no-open       # print the URL only
```

On macOS with more than one Docker context, add `--context colima-mira-lab`.

## Lab view

The panel opens on the **Lab** view when a lab is running. It shows:

- the lab title and the task sheet of each task;
- each check with its last result (`pass`, `fail` or `unknown`) and, when it fails, the reason;
- **Run checks**, which runs the same checks as `mira lab check`;
- **Hint** on a failing check. It reveals the next hint and counts on the same counter as `mira lab hint` and the
  AI tutor;
- the course's overview dashboard, when the lab runs with telemetry. See
  [Telemetry and dashboards](grafana.md).

The panel never shows solutions. `mira lab solution` stays a separate step on the command line.

## Course view

The **Course** view works with or without a running lab. It maps the eight labs with your progress, hint and
assisted counts, and can start or resume a lab when none is running. The panel opens on this view when no lab is
active.

## Limits

- The view is chosen when the page loads, and there is no URL that selects one. To switch, use the tabs. After
  `mira lab stop`, reload the page to start on the Course view.
- The panel always frames the overview board, not the board of the running lab. Open a lab's own board from its
  [URL](grafana.md#direct-links).
- The panel has one light theme and no kiosk mode.

## Security

The panel listens on `127.0.0.1` only and checks the `Host` and `Origin` headers of each request. It assumes a
single-user machine: any local process can reach the port and can run the lab's checks.
