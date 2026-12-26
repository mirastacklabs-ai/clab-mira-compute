# Compatibility

## Versions

| compute | Needs `mira` (mira-lab-core) |
|---|---|
| 0.2.2 | 0.3.0 or later |
| 0.2.1 | 0.3.0 or later |
| 0.2.0 | 0.3.0 or later |
| 0.1.0 | 0.2.0 or later |

## Platforms

| Platform | Support |
|---|---|
| macOS on Apple Silicon (Colima VM from `mira vm up`) | Supported, arm64. |
| Linux amd64 and arm64 (native Docker, cgroup v2) | Supported. |
| Windows | Not supported. |

The node image `ghcr.io/mirastacklabs-ai/mira-compute-node` is published for linux/amd64 and linux/arm64. CI replays
every lab on both architectures.

## AI harnesses

| Harness | Status |
|---|---|
| Claude Code 2.1.358, Sonnet | Tested on 2026-12-26 with `mira` 0.3.0, on M3. |
| opencode 2.4.5, `opencode/deepseek-v4.1-flash-free` | Tested on 2026-12-26 with `mira` 0.3.0, on M2. |

Both have known gaps: see [AI tutor](tutor.md#harnesses).

## Staying on compute 0.1.0

If you keep `mira` 0.2.0, `mira course add compute` refuses the newer course and leaves your installed one as it is.
To install 0.1.0, add it by its release URL:

```sh
mira course add https://github.com/mirastacklabs-ai/clab-mira-compute/releases/download/v0.1.0/course.tar.gz
```

## Documentation versions

The docs are published to the [GitHub wiki](https://github.com/mirastacklabs-ai/clab-mira-compute/wiki) on each release
tag. Older versions are the `docs/` folder at their tag.
