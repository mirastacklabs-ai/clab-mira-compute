# M8: Incident, "the server is slow"

Level: L4, capstone. You get a ticket, not a diagnosis.

```sh
mira lab start compute/m8
docker --context colima-mira-lab exec -it clab-mira-compute-m8-troubleshooting-node bash   # macOS
docker exec -it clab-mira-compute-m8-troubleshooting-node bash   # Linux
```

The tutor's `Shell:` line gives the same command.

## The ticket

> API slow, deploys hang on stop, process table growing. Please fix it without taking anything away, and write up
> what happened.

The server runs:

| Service | How you see it |
|---|---|
| An API that handles one request every 10 ms | `/run/m5/stats`: `p99_stretch` is request time / CPU time, 1.0 is ideal (a wait of up to 5 ms before a request starts is not counted) |
| A job service that runs short jobs | `m2-ctl start`, `stop` and `restart`, progress in `/run/m2/jobs` |
| A service that deploys stop and start | `m3-ctl start`, `stop` and `restart` |
| Other work, which belongs to someone and must keep running | |
| An SLO monitor | `/run/m8/slo` |

Source code for the services is in `/root/m8-troubleshooting-src/`. After a change, rebuild with
`make -C /root/m8-troubleshooting-src install` and restart the service.

## The SLO

The monitor takes one sample a second. A sample is **good** when all of these hold:

- the API's stats are fresh (at most 5 s old), in that second it ran, and it waited for a CPU no more than twice as
  long as it ran (`/proc/<pid>/schedstat`: run time, wait time);
- no dead entry older than 2 s is in the process table;
- the running service would accept a request to stop;
- the job service, the API and the other job are all running, not stopped.

p99 (task 3) is what users feel, but it also moves with the host; the SLO counts the waiting your fix controls.

The SLO is **at least 90% good samples over the last 5 minutes** (300 samples). `/run/m8/slo` shows
`window_s=<samples> good_pct=<share>`. `/run/m8/slo.why`
lists what each bad sample failed. After your last fix, the old bad samples need about 5 minutes to age out.

## A way to triage

Start wide, then narrow. For each resource (CPU, memory, disk, network, and the process table) ask the **USE**
questions: how busy is it (utilisation), is work waiting for it (saturation), and are there errors? Useful:
`top` (press 1), `vmstat 1`, `pidstat -u 1`, `ps -eo pid,ppid,stat,comm`, `pstree -p`.

Then go process by process: what state is it in, who started it, which signals does it ignore
(`/proc/<pid>/status`), which CPUs may it use (`taskset -pc <pid>`), which cgroup is it in (`/proc/<pid>/cgroup`)?

A ticket can have more than one cause. Fix one, then measure again.

## Task 1: Stop the process table growing

Find what fills the process table and fix it at its source. The job service must keep running jobs.

## Task 2: Make the service stop gracefully

`m3-ctl stop` must return in about a second, without a forced kill. Leave the service **running**.

## Task 3: Make the api fast again

The API's `p99_stretch` must be at most 1.5. Every other job must keep running and keep getting CPU: at least
500 ms of CPU time in 2 s for the job that competes with the API. Stopping, freezing or killing it does not count.

## Task 4: Hold the SLO and report

Hold the SLO for 5 minutes, then save `/root/results/m8-incident.txt`:

```text
cause_1=<one phrase>
cause_2=<one phrase>
cause_3=<one phrase>
fix_1=<one phrase>
fix_2=<one phrase>
fix_3=<one phrase>
detected_by=<tools you used>
```

Each cause names the mechanism, not the symptom.

Check your work with `mira lab check`; `mira lab hint --check <check-id>` helps with one check.

## What's real vs modelled

| Real | Modelled or limited |
|---|---|
| The processes, signals, `/proc`, the Linux scheduler and cgroup v2 | All services are small demo programs |
| The faults and their fixes behave as on a server | The process table stops growing at a cap, to protect the shared VM |
| Latency is measured per request, waiting for a CPU per second | It is a ratio, so it holds on fast and slow machines |
| The SLO rule and its error budget | The monitor is a lab script, not a monitoring system |
| | Two jobs are pinned to one CPU so the lab does not disturb other labs |
| | The same three faults come up every time |
