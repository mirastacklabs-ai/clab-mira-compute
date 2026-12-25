# Linux (native)

No VM is needed: the labs run on your own Docker engine.

## You need

- Linux on amd64 or arm64, with cgroup v2.
- Docker Engine, usable by your user.
- `mira` v0.3.0 or later: see [Getting started](../getting-started.md#1-install-mira). Use `os=linux` and your
  `arch`.

## Set up

```sh
mira doctor               # check what this machine is missing
mira course add compute
mira lab start compute/m1
```

`mira` uses your current docker context. `--context` or `MIRA_DOCKER_CONTEXT` override it.

Lab containers are privileged, and they share your kernel. Run the course on a machine where that is acceptable, or
in a VM of your own.

## Shell on a node

```sh
docker exec -it clab-mira-compute-m1-process-lifecycle-node bash
```
