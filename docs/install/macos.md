# macOS (Colima)

## You need

- A Mac with Apple Silicon.
- [Colima](https://github.com/abiosoft/colima) and the Docker CLI.
- `mira` v0.3.0 or later: see [Getting started](../getting-started.md#1-install-mira).

## Create the lab VM

```sh
mira course add compute
mira vm up --dry-run      # the plan and the commands, nothing changes
mira vm up                # create or start the VM
mira vm status
```

`mira vm up` creates a Colima profile named `mira-lab` (4 CPUs, 8 GiB memory, 40 GiB disk) with the docker context
`colima-mira-lab`. It does not touch your other Colima profiles.

## The docker context

- `mira` uses `colima-mira-lab` by default once that context exists. `--context` or `MIRA_DOCKER_CONTEXT` override
  it.
- Plain `docker` does not follow `mira`. Pass `--context colima-mira-lab` on every `docker` command for the lab.
- `colima start` can switch your global docker context. `mira` is not affected, because it passes its own.

## The home directory

`mira` keeps courses and progress in `~/.mira-lab`. If you set `MIRA_LAB_HOME`, it must be under `$HOME`: Colima
shares only your home directory with the VM.

## Stop the VM

```sh
mira lab stop
mira vm down
```
