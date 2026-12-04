---
user-invocable: true
name: yadm-commit
description: Execute yadm commits with conventional commit message format and emoji
---

# yadm-commit

## Workflow

2. **Pre-commit**: Run `yadm status`. If `--no-verify` flag is NOT present, execute pre-commit hooks (lint, build, docs generation)
3. **Stage**: If zero files staged, run `yadm add` for all modified/new files
4. **Diff analysis**: Execute `yadm diff --cached`. Parse changes to detect multiple distinct logical units
5. **Split decision**: If multiple logical units detected, prompt user to split into separate commits. Provide staged file groups per logical unit
6. **Message generation**: For each commit, construct message using format below
7. **Execute**: Run `yadm commit -m "<message>"`

## Commit Message Format

```
<emoji> <type>: <imperative_description>
```

### Types and Emoji (Conventional Commit)

| Type | Emoji | Use Case |
|------|-------|----------|
| `feat` | ✨ | New feature |
| `fix` | 🐛 | Bug fix |
| `docs` | 📝 | Documentation |
| `style` | 💄 | Formatting, missing semicolons, etc |
| `refactor` | ♻️ | Code refactor (no functional changes) |
| `perf` | ⚡ | Performance improvement |
| `test` | ✅ | Test additions/fixes |
| `chore` | 🔧 | Build/tooling changes |
| `revert` | 🗑️ | Revert to previous commit |
| `ci` | 👷 | CI/CD changes |

## Constraints

- First line: ≤72 characters, imperative mood, present tense
- Description: What the commit does, not what it did
- Atomic: Each commit = one logical change
- Auto-stage: If no files staged, stage all modified/new files

## Flags

- `--no-verify`: Skip pre-commit hooks
