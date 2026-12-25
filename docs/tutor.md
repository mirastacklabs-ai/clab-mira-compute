# Learn with your own AI tutor

`mira mcp` turns the AI assistant you already use into a lab instructor. It knows which lab and task you are on,
asks before it tells, ties what you observe to the concept it shows, climbs the hint ladder before giving commands,
and picks up where you stopped.

The course supplies **no AI**. You bring an MCP-capable harness (an assistant app or editor you already run); `mira`
supplies the classroom: lab state, checks, hints, read-only views, metrics, teaching notes and a course record.

## Set up

`mira mcp` is a stdio MCP server built into `mira` (see [Getting started](getting-started.md)). Add one entry to your
harness's MCP configuration. On Linux:

```json
{"mcpServers": {"mira": {"command": "mira", "args": ["mcp", "--course", "compute"]}}}
```

On macOS, name the lab VM's docker context:

```json
{"mcpServers": {"mira": {"command": "mira", "args": ["mcp", "--course", "compute", "--context", "colima-mira-lab"]}}}
```

If you use your own `MIRA_LAB_HOME`, set it in the server's environment too.

Then ask the assistant to start the course.

### Harnesses

| Harness | Status |
|---|---|
| Claude Code 2.1.358, Sonnet | Tested on 2026-12-26 with `mira` 0.3.0, on M3. |
| opencode 2.4.5, free model `opencode/deepseek-v4.1-flash-free` | Tested on 2026-12-26 with `mira` 0.3.0, on M2. |
| Other MCP-capable harnesses | **Not yet tested**. No claim is made. |

These were short sessions with an AI playing the learner, so they give no success rate. Known gaps:

- Claude Code cuts MCP server instructions at 4,096 characters, so the course's session rules are also at the top of
  each lab's teaching notes. A fix is planned for `mira` 0.3.2.
- opencode does not show server instructions.
- A demonstration may start without its duration line, or with no announcement at all.
- The tutor can slip: in these sessions Claude Code guessed a value it had not read, and opencode named a task's
  answer before it was asked.

#### Claude Code

Put the JSON for your system in `.mcp.json` of an empty directory, then start Claude Code there with:

```sh
claude --mcp-config .mcp.json --strict-mcp-config
```

This loads only the tutor. Approve `start_lab`, `apply`, `demo_fix`, `reset_lab`, `redo_task`, `stop_lab` and `resume`
one at a time; do not choose "always allow" for them.

#### opencode

Put the server in `opencode.json` in an empty directory, then run `opencode` there:

```json
{
  "$schema": "https://opencode.ai/config.json",
  "mcp": {
    "mira": {
      "type": "local",
      "command": ["mira", "mcp", "--course", "compute", "--context", "colima-mira-lab"],
      "enabled": true
    }
  }
}
```

On Linux, leave out `--context` and its value.

opencode by default runs MCP tools without asking you first, including the ones that change the lab (`start_lab`,
`apply`, `demo_fix`, `reset_lab`, `redo_task`, `stop_lab` and `resume`). The tutor is told to say what will change
before it calls one, but nothing stops a call the model decides to make. A message that
starts with `!` is run as a shell command, not sent to the tutor.

## What the tutor can do

- Show where you are: the course map, your lab and task, what is next.
- Run your checks (the same path as `mira lab check`) and reveal hints (the same counter as the CLI and the panel).
- Read lab state with a fixed list of read-only commands, listed in [Tutor commands](reference/tutor-commands.md).
- Query the lab's metrics when telemetry is on (see [Metrics](reference/metrics.md)).
- Use per-lab teaching notes. They are not published here, because they would spoil the labs.
- **Demonstrate**, only when you ask: run a command on the node, or apply the solution of one task.
- Start, resume, redo, reset and stop labs.

## What you run yourself

The tutor's read-only view is narrow on purpose. When it needs something it cannot read, it should ask you to run the
command and paste the output. This includes:

- `strace` and `perf`, which attach to a running program;
- reading files outside `/proc`, the cgroup CPU and memory files and `/root/results`, such as a service's state
  files under `/run`;
- reading source code and scripts;
- `taskset` and `chrt`.

If the tutor states something it could not have read, ask it how it knows.

## What it cannot do

- `mira mcp` runs nothing directly on your host. Its `show` tool is read-only. `apply` and `demo_fix` are not: they
  run commands as root inside the lab's privileged containers. From there a command can reach the lab VM and, through
  Colima's mount, your home directory. Approve each one.
- It cannot mark a check as passed: only a check can.
- It is a language model, so it can be wrong. Treat the checks as the ground truth, and each lab's "What's real vs
  modelled" section as the limit of what the lab shows.

## Demonstrations and assisted marks

A demonstration changes your lab. After one:

- every check of the marked task counts all its hints as revealed;
- checks of that task that newly pass are recorded **assisted**, not as your own work.

Ask the tutor to redo the task, or run `mira course redo <task>`, to rewind to its start and earn it yourself.

### Long demonstrations (M8)

The last task of M8 includes holding a service level for five minutes, so demonstrating it takes several minutes in a
single tool call. That can be longer than your harness's MCP tool timeout. Raise the timeout before you ask (in
Claude Code, the `MCP_TOOL_TIMEOUT` environment variable, in milliseconds), or do the task yourself.

## Progress and resume

Progress is a local file, `progress.json`, under `MIRA_LAB_HOME`. It records which checks passed and by whom
(`learner`, `assisted` or `replayed`) and the hints used. It survives stop, reset and upgrades. There are no accounts.

```sh
mira course                      # map and status
mira course resume [lab]         # continue where you stopped
mira course redo <task>          # restart a task from its beginning
mira course export               # a summary to hand to an instructor
mira course forget [lab]         # delete progress
```

Resume starts the lab fresh and replays the solution of the tasks you finished. Your own unfinished work in the
current task is lost, and that task starts from its beginning.

## Privacy

- `mira mcp` talks only to your harness, over stdio.
- Your harness and its model provider see the conversation and whatever the tools return: lab state, check results,
  command output and metrics from your lab, including anything you paste. Read their privacy terms.
- Progress stays on your machine. `mira course export` writes only what is in the progress record.
