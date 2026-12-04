---
name: plugin-manager
description: Create, inspect, edit or import repository-owned Vibe native plugins, including bundled agents, skills, prompts and scripts.
user-invocable: true
allowed-tools:
  - read_file
  - grep
  - bash
  - ask_user_question
---

# Plugin Manager

Ask whether the user wants to create, inspect, edit or import a plugin. Establish the repository, plugin identifier and intended capability. Inspect the manifest and bundled resources before proposing changes. Import external content as a local copy before editing; preserve the external source.

Use `scripts/management/artifacts.py` in the explicit deployment repository with a version 1 JSON request: `kind: "plugin"`, `action`, `id`, and `files` mapping plugin-relative paths to content. Imports also specify `source`; overwriting an existing local plugin requires explicit `force: true`.

The selected runtime is Vibe 3.0.4. Native `plugin.json` uses `https://agent-plugins.org/schemas/1.0.0/plugin.schema.json`. Preserve supported metadata and extension fields. Vibe-specific agents live under `ai.mistral.vibe/agents/`; bundled skills live under `skills/`. Consult the pinned runtime's native plugin loader when authoring other components; do not infer the whole schema from one existing plugin. Keep prompts and scripts with the components that reference them. No deletion or marketplace publishing is part of this workflow.

Run the editing script with the answers file, `--repo`, `--runtime-python`, and `--dry-run`. Review the returned diff, then apply the intended source edit without `--dry-run`. The script validates staged resources with the runtime loader before repository writes. It never deploys.

Use the management controller for required deployment/idempotency checks and an approved activity-derived live task in Podman. Independent checks must prove task completion and plugin capability use, including a negative control. Retain sanitized evidence and patch. Show the complete review, then obtain the single final deployment confirmation. Missing approval or evidence, failed tests, missing credentials or cancellation block deployment.
