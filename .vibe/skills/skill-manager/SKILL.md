---
name: skill-manager
description: Create, inspect, edit, or import repository-owned Mistral Vibe skills through conversation and validated answers-file requests.
user-invocable: true
allowed-tools:
  - read_file
  - bash
  - grep
  - ask_user_question
---

# Skill Manager

Ask whether the user wants to create, inspect, edit, or import a skill. Establish the target deployment repository and skill identifier. Ask targeted questions about intended tasks, invocation conditions, resources, and expected behavior. Keep the questions in the Vibe conversation; scripts never read stdin.

Inspect existing content before editing. External skills must be imported into the repository before editing; leave external sources unchanged. Preserve unrelated content and bundled resources. Keep references relative and portable; do not rewrite them to installed home paths. Write only resources the skill needs.

Collect the result as a version 1 JSON request with `kind: "skill"`, `action`, `id`, and `files` mapping artifact-relative paths to UTF-8 content. Use `source` for imports. `force: true` explicitly authorizes replacing an existing local artifact. Every skill requires `SKILL.md` with `name`, `description`, and boolean `user-invocable` frontmatter.

Use the repository's editing entry point with explicit paths:

```sh
python3 scripts/management/artifacts.py /path/to/answers.json \
  --repo /path/to/deployment-repository \
  --runtime-python /path/to/pinned-vibe/bin/python --dry-run
```

Review the returned diff, then run without `--dry-run` to apply the intended repository source edit. `scripts/init_skill.py` in this skill provides the same interface for skill requests. It loads the enforcement layer from the explicit repository, so a previously deployed skill can still use current repository logic.

Repository editing is separate from deployment. Required deployment validation, Podman idempotency and an approved live task must pass before final deployment review. Show source diff, live task patch and evidence, then obtain the single final deployment confirmation. Do not invoke direct `just deploy` to bypass the management gate. Missing tooling, credentials, approval, evidence or failed checks leave the workflow pending with repository work preserved.
