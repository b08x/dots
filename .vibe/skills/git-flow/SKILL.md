---
name: git-flow
description: "Provides guidance for git-flow branching model operations."
user-invocable: true
---

# Git Flow Workflow Skill

This skill provides guidance for using the git-flow branching model, a popular workflow for managing feature development, releases, and hotfixes in Git repositories.

## What is Git Flow?

Git flow is a branching model that defines a strict branching structure designed around project releases. It uses specific branch types for different purposes:

- **main** - Production-ready code
- **development** - Integration branch for features
- **feature/** - New features in development
- **release/** - Release preparation
- **hotfix/** - Emergency production fixes

## When to Use This Skill

Use this skill when:
- Starting new feature development
- Preparing a release
- Creating emergency hotfixes
- Finishing features or releases
- Needing git flow status or guidance

## Prerequisites

Ensure git-flow is installed:

```bash
# Fedora/RHEL
sudo dnf install gitflow

# Initialize in repository (first time only)
git flow init
```

When prompted during `git flow init`:
- Branch name for production releases: `main`
- Branch name for "next release" development: `development` (specify `development` instead of default `develop`)
- Feature branches prefix: `feature/`
- Bugfix branches prefix: `bugfix/`
- Release branches prefix: `release/`
- Hotfix branches prefix: `hotfix/`
- Support branches prefix: `support/`
- Version tag prefix: `v`

## Common Operations

### Start a Feature

To begin new feature development:

```bash
git flow feature start <feature-name>
```

This creates a new branch `feature/<feature-name>` from `development`.

**Work on the feature:**
- Make commits as normal
- Push feature branch if collaborating: `git push -u origin feature/<feature-name>`

### Finish a Feature

To merge a completed feature back to development:

```bash
git flow feature finish <feature-name>
```

This:
1. Merges `feature/<feature-name>` into `development`
2. Deletes the feature branch locally
3. Switches to `development` branch

**After finishing:**
```bash
git push origin development
git push origin --delete feature/<feature-name>  # if pushed earlier
```

### Start a Release

To prepare a new release:

```bash
git flow release start <version>
```

Example: `git flow release start 1.2.0`

This creates `release/<version>` from `development`.

**Release branch activities:**
- Bump version numbers
- Update changelog
- Fix release-blocking bugs only
- No new features

### Finish a Release

To complete a release:

```bash
git flow release finish <version>
```

This:
1. Merges `release/<version>` into `main`
2. Tags the release on `main`
3. Merges `release/<version>` back into `development`
4. Deletes the release branch

**Provide a tag message when prompted** (e.g., "Release version 1.2.0").

**After finishing:**
```bash
git push origin main
git push origin development
git push --tags
```

### Create a Hotfix

For urgent production fixes:

```bash
git flow hotfix start <version>
```

Example: `git flow hotfix start 1.2.1`

This creates `hotfix/<version>` from `main`.

**Hotfix activities:**
- Fix the critical bug
- Update version number
- Test thoroughly

### Finish a Hotfix

To complete a hotfix:

```bash
git flow hotfix finish <version>
```

This:
1. Merges `hotfix/<version>` into `main`
2. Tags the hotfix on `main`
3. Merges `hotfix/<version>` into `development`
4. Deletes the hotfix branch

**After finishing:**
```bash
git push origin main
git push origin development
git push --tags
```

## Quick Status Check

To see current git flow status:

```bash
# Current branch
git branch --show-current

# All feature branches
git branch | grep feature/

# All release branches
git branch | grep release/

# All hotfix branches
git branch | grep hotfix/

# Or use the provided script
./scripts/git-flow-status.sh
```

## Best Practices

1. **Feature branches** - One feature per branch, descriptive names
2. **Release branches** - Bug fixes only, no new features
3. **Hotfix branches** - Critical fixes only, minimal changes
4. **Always finish** - Don't manually merge; use `git flow finish`
5. **Push tags** - Remember `git push --tags` after releases
6. **Keep development updated** - Regularly merge features
7. **Document releases** - Update CHANGELOG.md on release branches

## Common Workflows

### Standard Feature Development

```bash
# 1. Start feature
git flow feature start user-authentication

# 2. Work on feature (make commits)
git commit -m "Add login form"
git commit -m "Add password validation"

# 3. Finish feature
git flow feature finish user-authentication

# 4. Push to remote
git push origin development
```

### Release Preparation

```bash
# 1. Start release
git flow release start 1.0.0

# 2. Update version numbers
# Edit package.json, version.rb, etc.

# 3. Update CHANGELOG.md
# Document changes in this release

# 4. Commit release prep
git commit -am "Bump version to 1.0.0"

# 5. Finish release
git flow release finish 1.0.0
# (Enter tag message when prompted)

# 6. Push everything
git push origin main
git push origin development
git push --tags
```

### Emergency Hotfix

```bash
# 1. Start hotfix
git flow hotfix start 1.0.1

# 2. Fix the bug
# Make minimal changes

# 3. Test thoroughly
# Verify fix works

# 4. Commit fix
git commit -am "Fix critical security vulnerability"

# 5. Finish hotfix
git flow hotfix finish 1.0.1
# (Enter tag message)

# 6. Push everything
git push origin main
git push origin development
git push --tags
```

## Troubleshooting

**Issue**: "Branch already exists"
**Solution**: Delete old branch first: `git branch -d feature/<name>`

**Issue**: "Not a git flow repository"
**Solution**: Initialize: `git flow init`

**Issue**: "Merge conflicts during finish"
**Solution**: Resolve conflicts, then `git flow <type> finish <name>` again

**Issue**: "Feature branch not pushed to remote"
**Solution**: Use `git push -u origin feature/<name>` if collaborating

## Additional Resources

### Reference Files

For detailed workflows and advanced techniques:
- **`references/workflows.md`** - Complete git flow workflows with diagrams
- **`references/best-practices.md`** - Team collaboration patterns

### Example Files

Common scenarios in `examples/`:
- **`feature-workflow.sh`** - Complete feature development example
- **`release-workflow.sh`** - Full release process example
- **`hotfix-workflow.sh`** - Emergency hotfix example

### Utility Scripts

Helper scripts in `scripts/`:
- **`git-flow-status.sh`** - Show current git flow state
- **`validate-branch.sh`** - Check if branch follows naming conventions

## Integration with Ansible Role

For the osbuild role development workflow:

```bash
# Start new feature (e.g., Card 004)
git flow feature start card-004-role-inversion

# Work on implementation
# ... make changes ...
git commit -am "Implement Ansible role inversion pattern"

# Finish feature
git flow feature finish card-004-role-inversion

# Push to development
git push origin development
```

## Summary

Git flow provides structure for collaborative development:
- **Features** from `development` → back to `development`
- **Releases** from `development` → to `main` + `development`
- **Hotfixes** from `main` → to `main` + `development`

Always use `git flow finish` commands to ensure proper merging and tagging.
