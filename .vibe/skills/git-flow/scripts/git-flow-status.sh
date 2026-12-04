#!/bin/bash
# Git Flow status checker - shows current state

set -e

echo "════════════════════════════════════════════════════════════════"
echo "                    GIT FLOW STATUS                             "
echo "════════════════════════════════════════════════════════════════"
echo

# Check if in git repository
if ! git rev-parse --git-dir > /dev/null 2>&1; then
    echo "✗ Not a git repository"
    exit 1
fi

# Check if git flow is initialized
if ! git config --get gitflow.branch.master > /dev/null 2>&1; then
    echo "⚠ Git flow not initialized"
    echo "  Run: git flow init"
    exit 1
fi

# Current branch
CURRENT_BRANCH=$(git branch --show-current)
echo "Current Branch: $CURRENT_BRANCH"
echo

# Production branch
MAIN_BRANCH=$(git config --get gitflow.branch.master || echo "main")
DEVELOP_BRANCH=$(git config --get gitflow.branch.develop || echo "development")

echo "────────────────────────────────────────────────────────────────"
echo "Main Branches:"
echo "────────────────────────────────────────────────────────────────"
echo "  Production:  $MAIN_BRANCH"
echo "  Development: $DEVELOP_BRANCH"
echo

# Feature branches
echo "────────────────────────────────────────────────────────────────"
echo "Feature Branches:"
echo "────────────────────────────────────────────────────────────────"
FEATURE_PREFIX=$(git config --get gitflow.prefix.feature || echo "feature/")
FEATURES=$(git branch | grep "^..${FEATURE_PREFIX}" | sed "s/^..${FEATURE_PREFIX}//")

if [ -z "$FEATURES" ]; then
    echo "  (none)"
else
    echo "$FEATURES" | while read -r feature; do
        if [ "$CURRENT_BRANCH" = "${FEATURE_PREFIX}${feature}" ]; then
            echo "  → $feature (current)"
        else
            echo "    $feature"
        fi
    done
fi
echo

# Release branches
echo "────────────────────────────────────────────────────────────────"
echo "Release Branches:"
echo "────────────────────────────────────────────────────────────────"
RELEASE_PREFIX=$(git config --get gitflow.prefix.release || echo "release/")
RELEASES=$(git branch | grep "^..${RELEASE_PREFIX}" | sed "s/^..${RELEASE_PREFIX}//")

if [ -z "$RELEASES" ]; then
    echo "  (none)"
else
    echo "$RELEASES" | while read -r release; do
        if [ "$CURRENT_BRANCH" = "${RELEASE_PREFIX}${release}" ]; then
            echo "  → $release (current)"
        else
            echo "    $release"
        fi
    done
fi
echo

# Hotfix branches
echo "────────────────────────────────────────────────────────────────"
echo "Hotfix Branches:"
echo "────────────────────────────────────────────────────────────────"
HOTFIX_PREFIX=$(git config --get gitflow.prefix.hotfix || echo "hotfix/")
HOTFIXES=$(git branch | grep "^..${HOTFIX_PREFIX}" | sed "s/^..${HOTFIX_PREFIX}//")

if [ -z "$HOTFIXES" ]; then
    echo "  (none)"
else
    echo "$HOTFIXES" | while read -r hotfix; do
        if [ "$CURRENT_BRANCH" = "${HOTFIX_PREFIX}${hotfix}" ]; then
            echo "  → $hotfix (current)"
        else
            echo "    $hotfix"
        fi
    done
fi
echo

# Recent tags
echo "────────────────────────────────────────────────────────────────"
echo "Recent Tags (releases):"
echo "────────────────────────────────────────────────────────────────"
RECENT_TAGS=$(git tag --sort=-creatordate | head -5)

if [ -z "$RECENT_TAGS" ]; then
    echo "  (none)"
else
    echo "$RECENT_TAGS" | while read -r tag; do
        TAG_DATE=$(git log -1 --format=%ai "$tag" | cut -d' ' -f1)
        echo "  $tag ($TAG_DATE)"
    done
fi
echo

# Working tree status
echo "────────────────────────────────────────────────────────────────"
echo "Working Tree:"
echo "────────────────────────────────────────────────────────────────"

if git diff-index --quiet HEAD --; then
    echo "  ✓ Clean (no uncommitted changes)"
else
    echo "  ⚠ Uncommitted changes present"
    git status --short | head -10
fi
echo

echo "════════════════════════════════════════════════════════════════"
