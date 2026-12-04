# yadm-commit

A bash script that implements conventional commit workflow for yadm repositories, following the guidelines described in the yadm-commit skill.

## Usage

### Basic Usage
```bash
yadm-commit
```

### Options
```bash
yadm-commit [--no-verify]
```

- `--no-verify`: Skip pre-commit hooks (lint, build, docs generation)

## Workflow

The script follows this step-by-step process:

1. **Pre-commit**: Runs `yadm status` to check current state
   - Skips if `--no-verify` flag is present
   - Includes pre-commit hooks for linting, building, and documentation generation

2. **Auto-stage**: If no files are staged, runs `yadm add` for all modified/new files
   - Automatically detects unstaged changes
   - Provides feedback on staging progress

3. **Diff Analysis**: Analyzes staged changes to detect logical units
   - Categorizes files into types (code, tests, docs, config, scripts, etc.)
   - Detects if multiple logical changes are grouped together

4. **Message Generation**: Prompts user for commit message
   - Uses conventional commit format with emojis
   - Available types:
     - ✨ feat: New feature
     - 🐛 fix: Bug fix
     - 📝 docs: Documentation
     - 💄 style: Formatting
     - ♻️ refactor: Code refactor
     - ⚡ perf: Performance improvement
     - ✅ test: Test additions/fixes
     - 🔧 chore: Build/tooling changes
     - 🗑️ revert: Revert to previous commit
     - 👷 ci: CI/CD changes

5. **Commit Execution**: Runs `yadm commit` with generated message
   - Enforces commit message length <= 72 characters
   - Uses imperative mood and present tense
   - Atomic commits with single logical change

## Examples

### Single Change (New Feature)
```bash
yadm-commit
# Output: Enter commit message for logical unit 'main':
# Example: ✨ feat: Add user authentication system
# Result: ✨ feat: Add user authentication system
```

### Skip Pre-commit Checks
```bash
yadm-commit --no-verify
# Skips: yadm status, linting, building, docs generation
```

### Bug Fix
```bash
yadm-commit
# Output: Enter commit message for logical unit 'main':
# Example: 🐛 fix: Resolve login authentication issue
# Result: 🐛 fix: Resolve login authentication issue
```

## Features

- **Conventional Commits**: Follows conventional commit format with emojis
- **Smart Staging**: Auto-stages unstaged files when needed
- **Logical Unit Detection**: Identifies separate changes that might need splitting
- **Input Validation**: Ensures commit messages follow best practices
- **Safety Checks**: Multiple confirmation steps to prevent accidental commits
- **Helpful Feedback**: Clear output and progress messages

## Requirements

- yadm must be installed and configured
- Bash environment (tested on macOS and Linux)
- Optional: Pre-commit hooks setup (optional, skipped with --no-verify)

## Notes

- The script enforces atomic commits (single logical change per commit)
- If multiple logical units are detected, it suggests splitting
- Commit messages are limited to 72 characters for the first line
- Uses imperative mood and present tense as per conventional commit standards

## Troubleshooting

### "No such file or directory" error
Ensure you're running this script from your yadm repository root directory.

### "yadm: command not found"
Install yadm: `brew install yadm` (macOS) or `sudo apt-get install yadm` (Ubuntu/Debian)

### Commit fails after `--no-verify`
Check that you're in the correct directory and that yadm is properly initialized.