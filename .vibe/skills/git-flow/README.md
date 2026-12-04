# Git Flow Skill

A comprehensive skill for using the git-flow branching model with Claude Code.

## Installation

The skill is located at: `~/.syncopated/skills/git-flow/`

Claude Code will automatically discover it.

## Usage

Trigger this skill by asking:
- "start a feature"
- "create a release"
- "finish a feature"
- "create a hotfix"
- "use git flow"
- "check git flow status"

## Contents

### SKILL.md
Core git flow guidance with common operations and workflows.

### references/workflows.md
Detailed workflows with diagrams, advanced patterns, and team collaboration strategies.

### examples/
- `feature-workflow.sh` - Complete feature development example
- `release-workflow.sh` - Full release process example

### scripts/
- `git-flow-status.sh` - Display current git flow state

## Quick Start

```bash
# Initialize git flow in your repository
cd your-project
git flow init

# Check current status
~/.syncopated/skills/git-flow/scripts/git-flow-status.sh

# Start a feature
git flow feature start my-feature

# Finish a feature
git flow feature finish my-feature
```

## Structure

```
git-flow/
├── SKILL.md                    # Core skill (1,800 words)
├── README.md                   # This file
├── references/
│   └── workflows.md            # Detailed workflows (4,500 words)
├── examples/
│   ├── feature-workflow.sh     # Feature example
│   └── release-workflow.sh     # Release example
└── scripts/
    └── git-flow-status.sh      # Status checker utility
```

## Prerequisites

Install git-flow on Fedora:

```bash
sudo dnf install gitflow
```

## Best Practices

1. Always start features from `development`
2. Use `git flow finish` commands (don't merge manually)
3. Tag all releases with meaningful messages
4. Update CHANGELOG.md on release branches
5. Test before finishing features/releases
6. Remember to push tags: `git push --tags`

## Progressive Disclosure

- **SKILL.md**: Always loaded when skill triggers - common operations
- **references/workflows.md**: Loaded when detailed workflows needed
- **examples/*.sh**: Reference when learning workflow patterns
- **scripts/*.sh**: Execute for status checks and utilities

## Testing

Run the example workflows in a test repository:

```bash
# Create test repo
mkdir test-gitflow && cd test-gitflow
git init
git commit --allow-empty -m "Initial commit"

# Initialize git flow
git flow init

# Run feature example
~/.syncopated/skills/git-flow/examples/feature-workflow.sh
```

## Integration with Development Workflow

For the osbuild ansible role development:

```bash
# Start card implementation
git flow feature start card-005-iso-variants

# Work on implementation
# ... make changes ...

# Finish feature
git flow feature finish card-005-iso-variants

# Push to development
git push origin development
```

## Resources

- Git Flow original blog: https://nvie.com/posts/a-successful-git-branching-model/
- Git Flow AVH Edition: https://github.com/petervanderdoes/gitflow-avh
- Official git-flow: https://github.com/nvie/gitflow

## Validation

Skill follows best practices:
- ✅ Third-person description with trigger phrases
- ✅ Imperative form throughout
- ✅ Lean SKILL.md (~1,800 words)
- ✅ Detailed content in references/
- ✅ Working examples provided
- ✅ Utility scripts included
- ✅ Progressive disclosure implemented

## Author

Created following plugin-dev skill-development best practices.
