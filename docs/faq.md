# FAQ

## What do I need to know first?

A working knowledge of a Linux shell. M1 starts from how processes are born and end.

## Is it real Linux?

The processes, signals, syscalls, `/proc`, the CPU scheduler and cgroup v2 are real: they are the kernel of the lab
host. The applications are small programs written to have a particular fault. Each lab has a "What's real vs
modelled" section.

## What is not covered?

NUMA and multi-socket behaviour, hardware performance counters (`perf` uses software events only) and absolute CPU
numbers, which depend on your machine.

## Do the labs share a kernel?

Yes. Every lab node is a container on the same kernel. The PIDs you see are the container's own view, while some
numbers, such as the load average, cover the whole host.

## Can I run two labs at once?

One lab is active per docker context.

## Do I need the AI tutor?

No. The task sheets, checks and hints work on their own. The [tutor](tutor.md) is optional and uses an assistant you
already have.

## Where is my progress?

In `progress.json` under `MIRA_LAB_HOME` (default `~/.mira-lab`). `mira course` shows it.

## Where are the solutions?

`mira lab solution` prints the worked solution of the running lab. This site does not publish solutions.

## Does it need the internet?

To install, and to pull images on the first start. After that the labs run on your machine. An AI harness talks to its
own model provider.
