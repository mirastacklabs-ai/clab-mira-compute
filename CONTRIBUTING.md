# Contributing

The plan and the lab briefs are in `docs/plans/`. The lab contract in the plan binds every lab; `labs/m1-process-lifecycle`
is the reference to copy.

## Rules

- Tools run in containers; install nothing on the host. `make dev-mira` downloads `mira` into the gitignored `.dev/`.
- Labs run on the docker context `colima-mira`; lint and image builds use `colima`.
- Stage files by name and sign off commits (`git commit -s`).
- Shared files (`images/`, `Makefile`, `course.yaml`, `.github/`, root docs) change through the course controller.
- `make lint` must be clean. `make help` lists the targets.

## Dev loop

```sh
# controller, once per Dockerfile change:
make image image-smoke

# author, in their own worktree:
git -C <main checkout> worktree add <main checkout>-wt/<lab> -b lab/<lab> k0-k4
cd <main checkout>-wt/<lab>
make dev-mira
export MIRA_LAB_HOME="$PWD/.dev/home" MIRA_DOCKER_CONTEXT=colima-mira
.dev/mira course add ./                        # again after every edit, with the lab stopped
.dev/mira lab start compute/<alias>
.dev/mira lab check                            # must fail
.dev/mira lab solution --apply --yes
.dev/mira lab check                            # must pass
.dev/mira lab stop
.dev/mira lab verify compute/<alias> --verbose > .dev/verify.log 2>&1
```

Never pass `--name` to `mira lab start`: the default name keeps containers unique per lab.

## Things that bite

- `expect.regex` sees the raw stdout. A trailing newline defeats `$`, so print an anchored value with
  `printf 'key=%s' "$v"`, not `echo`.
- Files are installed without the exec bit: run scripts as `sh /opt/lab/x.sh`, or `install -m 755` them in `start.sh`.
- Every topology sets `topology.defaults.kind: linux` and every `lab.yaml` sets `telemetry: false`.
