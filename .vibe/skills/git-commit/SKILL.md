---
name: git-commit
description: "Enforce conventional Git commits with emoji prefixes"
user-invocable: true
---

# Git Commit Enforcement

## EXECUTION

1. **Branch Guard**: If `git rev-parse --abbrev-ref HEAD` ∈ {main,master}, ABORT. Ask: "Create branch? [y/N]". If Y: `git checkout -b <type>/<user>/<kebab-desc>` using commit type from diff.
2. **Pre-commit**: Unless `--no-verify`, run: `pnpm lint && pnpm build` (JS) OR `bundle exec rubocop` (Ruby) OR language equivalent. FAIL → prompt: "[Fix/Force/Abort]".
3. **Stage**: If `git diff --cached --stat` = empty, `git add -u && git add .`
4. **Analyze**: Run `git diff --cached`. IF >1 logical change set → prompt: "Split into N commits? [y/N]". If Y: loop through change sets with user-guided staging.
5. **Message**: Generate commit: `<emoji> <type>: <imperative-desc>`. Max 72 chars. Emoji from CANONICAL_TABLE only.
6. **Commit**: `git commit -m "<message>"`
7. **Verify**: `git log -1 --pretty=full` → confirm message matches diff.

## CONFIG

### CANONICAL_TABLE (single source of truth)

| Emoji | Type | Use When |
|-------|------|----------|
| ✨ | feat | New user-facing functionality |
| 🐛 | fix | Bug repair |
| 📝 | docs | Documentation or code comments |
| 💄 | style | Formatting, missing semicolons, whitespace |
| ♻️ | refactor | Non-functional code restructuring |
| ⚡️ | perf | Performance optimization |
| ✅ | test | Test additions or fixes |
| 🔧 | chore | Build system, tooling, configs |
| 🗑️ | revert | Undoing previous commits |
| 🚀 | ci | CI/CD pipeline changes |
| 🔒 | fix | Security patches |
| 🧪 | test | Adding failing test for future implementation |
| 🚧 | wip | In-progress work (do not push to remote) |

## RULES

- **Atomicity**: ONE logical change per commit. Split if diff touches unrelated subsystems.
- **Format**: `<emoji> <type>: <50-72 char imperative description>`. NO period at end.
- **Branch**: IF on main/master → MUST create branch. Pattern: `<type>/<git-user>/<kebab-case>`
- **Pre-commit**: Default = run linter + build. Skip ONLY with `--no-verify`.
- **Overrides**: User can force with `--force-main` (commit to main) or `--no-verify` (skip checks). Log override in commit body.
- **Validation**: Before commit, display: `[EMOJI] [TYPE]: [MESSAGE]` + diff stat. Ask: "Confirm? [Y/n]"

## ARGUMENTS

| Flag | Effect |
|------|--------|
| `--no-verify` | Skip lint/build checks |
| `--force-main` | Allow commit to main/master branch |
| `--amend` | Amend previous commit |
