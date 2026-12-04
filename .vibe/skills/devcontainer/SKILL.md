---
name: devcontainer
description: "Execute project tooling and tests inside the project's development container: detect the environment definition (.devcontainer/ or .devcontainer.json), bring it up with the devcontainer CLI, run every command non-interactively via `devcontainer exec`, and tear it down when the task completes. Use whenever build, test, lint, mutation, scan, or load commands must run in the project's pinned, reproducible execution environment instead of on the bare host."
user-invocable: true
---

# Devcontainer execution

## Purpose

Tests and tooling only count in the environment the project pins. This
skill defines the recipe for running any command inside the project's
devcontainer: detect, up, exec, teardown. It makes no assumptions about
which container runtime backs the environment — the devcontainer CLI
abstracts Docker and Podman.

## Step 1 — Detect the environment

Look for an environment definition at the project root:

```bash
ls .devcontainer/devcontainer.json .devcontainer.json
```

Exactly one of them defines the environment. Rules:

- Found — record the workspace folder path (the project root) and
  proceed to Step 2.
- None — STOP. Do not invent an environment, do not fall back to the
  bare host silently. Report the absence to the orchestrator (phase
  subagents) or the user (primary agents): who ran what and why the
  environment is a prerequisite.

## Step 2 — Bring the container up

Bring the environment up once per task (a phase agent's whole task, not
per command). The CLI reuses a running container for the same workspace,
so an `up` on an already-running environment is a no-op check:

```bash
devcontainer up --workspace-folder <project-root>
```

If the `devcontainer` binary is not on PATH, use the npm-bundled CLI:

```bash
npx @devcontainers/cli up --workspace-folder <project-root>
```

Notes:

- `--remove-existing-container` forces a rebuild — use it only when the
  definition or image changed, never as a habit between runs.
- Up output includes the container's workspace mount (typically
  `/workspaces/<name>`); carry it into Step 3 when a command needs an
  explicit working directory.
- If up fails, report the build error verbatim; do not retry in a loop.

## Step 3 — Execute commands inside

Run every command, one at a time, through `exec`. Exit codes propagate
to the host, so a command's verdict is trustworthy as-is:

```bash
devcontainer exec --workspace-folder <project-root> -- <command...>
```

Examples of the normal test/build/scan forms:

```bash
devcontainer exec --workspace-folder <project-root> -- npm ci
devcontainer exec --workspace-folder <project-root> -- npx vitest run
devcontainer exec --workspace-folder <project-root> -- npx playwright test
devcontainer exec --workspace-folder <project-root> -- npx stryker run
```

`exec` starts in the workspace folder defined by the environment
(`workspaceFolder`, default `/workspaces/<name>`) — do not prefix
commands with a bare `cd` unless the definition changes directory.
Long-running commands (builds, E2E suites, load runs) keep their
output; prefer quiet flags on tools that support them.

Environment: `exec` inherits the environment the container was brought
up with. Never pass secrets as inline command arguments; environment
variables flow from the devcontainer definition or the up environment.

## Step 4 — Teardown when the task completes

When your task (phase, story, story slice) is done, remove the
environment you brought up:

```bash
devcontainer rm --workspace-folder <project-root>
```

Use `rm --workspace-folder` only for containers you brought up; if a
container for the workspace was already running when you started,
restore it to its prior state instead (do not remove others' runtime
state) — check with `devcontainer exec --workspace-folder <project-root>
-- true` before your first `up` if the distinction matters.

## Rules

- Commands that verify anything (tests, builds, lints, scans, load runs)
  run inside the environment or they did not run.
- One environment per workspace; do not create parallel copies with
  alternate names.
- Never mutate the environment definition to make a command pass —
  report the mismatch instead.
- A failing `up` or `exec` is evidence, not an obstacle: capture the
  error output, the failing command, and the environment you used.
