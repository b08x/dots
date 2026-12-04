# Git Flow Detailed Workflows

This reference provides comprehensive git flow workflows with visual diagrams and detailed explanations.

## Branch Model Overview

```
main ──────────●────────────●────────────●──────────▶
               │            │            │
               │  (release) │  (hotfix)  │
               │            │            │
development ───●──┬──┬──┬───●────────────●──────────▶
                  │  │  │
       (features) │  │  │
                  ▼  ▼  ▼
```

## Complete Feature Workflow

### Phase 1: Start Feature

```bash
# Check current branch (should be development)
git checkout development
git pull origin development

# Start new feature
git flow feature start user-profile-page

# Verify branch created
git branch --show-current  # feature/user-profile-page
```

### Phase 2: Development

```bash
# Make changes
vim src/components/UserProfile.jsx

# Commit incrementally
git add src/components/UserProfile.jsx
git commit -m "Add user profile component structure"

# Continue development
vim src/components/UserProfile.jsx
git commit -am "Add profile data fetching"

# Push to collaborate (optional)
git push -u origin feature/user-profile-page
```

### Phase 3: Pre-Finish Checks

```bash
# Ensure development is up to date
git checkout development
git pull origin development

# Return to feature
git checkout feature/user-profile-page

# Rebase on development (if needed)
git rebase development

# Run tests
npm test

# Check code quality
npm run lint
```

### Phase 4: Finish Feature

```bash
# Finish feature (merges to development)
git flow feature finish user-profile-page

# Verify back on development
git branch --show-current  # development

# Push development
git push origin development

# Clean up remote feature branch (if pushed)
git push origin --delete feature/user-profile-page
```

## Complete Release Workflow

### Phase 1: Prepare Release

```bash
# Ensure development is stable
git checkout development
git pull origin development

# Run full test suite
npm test
npm run integration-test

# Start release
git flow release start 2.1.0

# Verify branch
git branch --show-current  # release/2.1.0
```

### Phase 2: Release Activities

```bash
# Update version in package.json
sed -i 's/"version": ".*"/"version": "2.1.0"/' package.json
git add package.json
git commit -m "Bump version to 2.1.0"

# Update CHANGELOG.md
cat >> CHANGELOG.md <<EOF

## [2.1.0] - $(date +%Y-%m-%d)

### Added
- User profile page with avatar upload
- Real-time notification system

### Fixed
- Login form validation edge cases
- Memory leak in dashboard component

### Changed
- Upgraded React to 18.2.0
- Improved API error handling
EOF

git add CHANGELOG.md
git commit -m "Update CHANGELOG for 2.1.0"

# Build and test release
npm run build
npm test

# Fix any release-blocking bugs
# NO NEW FEATURES!
```

### Phase 3: Finish Release

```bash
# Finish release
git flow release finish 2.1.0

# Git will prompt for tag message:
# "Release version 2.1.0 - User profiles and notifications"

# Verify on main
git checkout main
git log -1 --oneline  # Should show merge commit

# Push everything
git push origin main
git push origin development
git push --tags

# Verify tag created
git tag -l | grep 2.1.0
```

### Phase 4: Post-Release

```bash
# Deploy to production
# (your deployment process)

# Create GitHub release
gh release create v2.1.0 \
  --title "Version 2.1.0" \
  --notes "See CHANGELOG.md for details"

# Notify team
echo "Release 2.1.0 deployed to production" | \
  slack-cli --channel releases
```

## Complete Hotfix Workflow

### Phase 1: Emergency Response

```bash
# Production issue detected!
# Current version: 2.1.0

# Ensure main is current
git checkout main
git pull origin main

# Start hotfix
git flow hotfix start 2.1.1

# Verify branch
git branch --show-current  # hotfix/2.1.1
```

### Phase 2: Fix the Bug

```bash
# Identify the issue
# e.g., SQL injection vulnerability in login

# Fix the bug
vim src/auth/login.js

# Add specific fix
git add src/auth/login.js
git commit -m "Fix SQL injection in login handler"

# Update version
sed -i 's/"version": "2.1.0"/"version": "2.1.1"/' package.json
git add package.json
git commit -m "Bump version to 2.1.1"

# Update CHANGELOG
cat >> CHANGELOG.md <<EOF

## [2.1.1] - $(date +%Y-%m-%d)

### Security
- Fixed SQL injection vulnerability in login handler
EOF

git add CHANGELOG.md
git commit -m "Document hotfix in CHANGELOG"

# Test thoroughly
npm test
npm run security-scan
```

### Phase 3: Finish Hotfix

```bash
# Finish hotfix
git flow hotfix finish 2.1.1

# Tag message:
# "Hotfix 2.1.1 - Security vulnerability fix"

# Push everything
git push origin main
git push origin development
git push --tags

# Emergency deploy
# (your deployment process)
```

## Advanced Patterns

### Collaborative Feature Development

Multiple developers on same feature:

```bash
# Developer A starts feature
git flow feature start shared-feature

# Push feature branch
git push -u origin feature/shared-feature

# Developer B joins
git fetch origin
git checkout feature/shared-feature

# Both developers work
# Regular git workflow: pull, commit, push

# Developer A finishes
git flow feature finish shared-feature
git push origin development
git push origin --delete feature/shared-feature
```

### Long-Running Features

For features taking weeks/months:

```bash
# Start feature
git flow feature start long-feature

# Regularly sync with development
git checkout development
git pull origin development
git checkout feature/long-feature
git merge development  # or rebase

# Continue working
# Repeat sync weekly

# When ready, finish as normal
git flow feature finish long-feature
```

### Release Candidates

For tested releases:

```bash
# Start release
git flow release start 3.0.0

# Create RC tag
git tag -a v3.0.0-rc1 -m "Release candidate 1"
git push --tags

# Deploy to staging
# Test extensively

# If issues found, fix on release branch
git commit -am "Fix issue found in RC1"

# Create RC2
git tag -a v3.0.0-rc2 -m "Release candidate 2"
git push --tags

# When stable, finish release
git flow release finish 3.0.0
```

### Hotfix from Specific Tag

If main has moved forward:

```bash
# Check out specific version
git checkout tags/v2.0.0

# Create hotfix branch manually
git checkout -b hotfix/2.0.1

# Fix bug
git commit -am "Fix critical bug"

# Merge to main
git checkout main
git merge hotfix/2.0.1
git tag -a v2.0.1 -m "Hotfix 2.0.1"

# Merge to development
git checkout development
git merge hotfix/2.0.1

# Push
git push origin main development --tags
git branch -d hotfix/2.0.1
```

## Team Workflows

### Solo Developer

```
feature → development → release → main
  ↓            ↓            ↓        ↓
  WIP     Integration     Ready  Production
```

Simplified workflow:
- Create features as needed
- Merge to development when done
- Release when development is stable
- Hotfix production issues

### Small Team (2-5 developers)

```
feature-a ──┐
feature-b ──┤
feature-c ──┴→ development → release → main
```

Coordination needed:
- Daily development syncs
- Feature branch code reviews
- Coordinated releases
- Shared hotfix responsibility

### Large Team (6+ developers)

```
team-a/feature-1 ──┐
team-a/feature-2 ──┤
team-b/feature-3 ──┼→ development → release → main
team-b/feature-4 ──┤
team-c/feature-5 ──┘
```

Additional structure:
- Team-specific feature prefixes
- Release manager role
- Automated CI/CD
- Scheduled release windows

## Conflict Resolution

### Merge Conflicts During Feature Finish

```bash
# Attempt finish
git flow feature finish my-feature

# If conflicts:
# Auto-merging src/app.js
# CONFLICT (content): Merge conflict in src/app.js

# Resolve conflicts
vim src/app.js  # Fix conflicts
git add src/app.js

# Complete the merge
git commit

# Feature finish completes
```

### Conflicts During Release Finish

```bash
# Finish release
git flow release finish 1.0.0

# If conflicts merging to main:
# Resolve and commit

# If conflicts merging back to development:
git checkout development
# Resolve conflicts
git add .
git commit
git merge release/1.0.0

# Clean up
git branch -d release/1.0.0
```

## Git Flow Configuration

### Custom Branch Prefixes

```bash
# Initialize with custom prefixes
git flow init

# When prompted:
# Branch name for production releases: [main]
# Branch name for "next release" development: [develop] development
# Feature branches prefix: feat/
# Release branches prefix: rel/
# Hotfix branches prefix: fix/
# Support branches prefix: support/
# Version tag prefix: v
```

### Per-Repository Configuration

Stored in `.git/config`:

```ini
[gitflow "branch"]
    master = main
    develop = development
[gitflow "prefix"]
    feature = feature/
    bugfix = bugfix/
    release = release/
    hotfix = hotfix/
    support = support/
    versiontag = v
```

## Best Practices Summary

1. **Always start from development** - Features should branch from development
2. **One feature, one branch** - Don't mix multiple features
3. **Finish don't merge** - Use `git flow finish` commands
4. **Tag all releases** - Provide meaningful tag messages
5. **Update CHANGELOG** - Document changes on release branches
6. **Test before finishing** - Run tests before finishing features/releases
7. **Sync regularly** - Keep long-running branches updated with development
8. **Hotfix sparingly** - Only for production emergencies
9. **Push tags** - Don't forget `git push --tags`
10. **Clean up** - Delete remote feature branches after finishing

## Common Mistakes

### ❌ Merging features to main directly
Use git flow finish to merge through development

### ❌ Creating features from main
Always start features from development

### ❌ Adding features to release branches
Release branches are for fixes only

### ❌ Forgetting to push tags
Tags must be pushed explicitly

### ❌ Not updating development after hotfix
Hotfix changes must go to both main and development

### ❌ Manual merges instead of git flow finish
Use the git flow commands for consistency

## Migration from Manual Branching

### Step 1: Establish main and development

```bash
# Ensure main exists
git checkout main

# Create development if needed
git checkout -b development
git push -u origin development
```

### Step 2: Initialize git flow

```bash
git flow init
# Set main for production, development for next release
```

### Step 3: Migrate existing feature branches

```bash
# Rename to git flow convention
git branch -m my-feature feature/my-feature

# Or start fresh
git flow feature start my-feature
git cherry-pick <commits-from-old-branch>
```

### Step 4: Establish workflow

Document team workflow:
- Feature naming conventions
- Release schedule
- Code review process
- Deployment pipeline

## Tools and Integrations

### Git Flow AVH Edition

Enhanced git-flow fork:
```bash
# Install
sudo dnf install gitflow-avh

# Additional features:
# - Fetching before operations
# - Delete remote branches automatically
# - Support for git-flow hooks
```

### IDE Integration

**VS Code**: GitFlow extension
**IntelliJ**: Built-in Git Flow support
**GitKraken**: Visual git flow interface

### CI/CD Integration

Example GitHub Actions:

```yaml
name: Feature CI
on:
  push:
    branches:
      - 'feature/**'
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v2
      - run: npm test
```

## References

- Official git-flow: https://github.com/nvie/gitflow
- AVH Edition: https://github.com/petervanderdoes/gitflow-avh
- Original blog post: https://nvie.com/posts/a-successful-git-branching-model/
