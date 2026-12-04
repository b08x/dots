#!/bin/bash
# Complete release workflow example

set -e

VERSION="1.2.0"

echo "=== Git Flow Release Workflow Example ==="
echo

# Ensure on development
git checkout development
git pull origin development

# Start release
echo "1. Starting release: $VERSION"
git flow release start $VERSION

# Update version numbers
echo "2. Updating version numbers..."
if [ -f package.json ]; then
    sed -i "s/\"version\": \".*\"/\"version\": \"$VERSION\"/" package.json
    git add package.json
    git commit -m "Bump version to $VERSION"
fi

# Update CHANGELOG
echo "3. Updating CHANGELOG..."
cat >> CHANGELOG.md <<EOF

## [$VERSION] - $(date +%Y-%m-%d)

### Added
- User dashboard with real-time stats
- Export functionality for reports

### Fixed
- Login redirect issue
- Memory leak in notification system

### Changed
- Improved API error handling
- Updated dependencies
EOF

git add CHANGELOG.md
git commit -m "Update CHANGELOG for $VERSION"

# Build and test
echo "4. Building and testing..."
# npm run build  # Uncomment in real workflow
# npm test       # Uncomment in real workflow

echo "5. Finishing release..."
echo "   Tag message: Release version $VERSION"
git flow release finish -m "Release version $VERSION" $VERSION

echo
echo "✓ Release $VERSION completed"
echo "  Next steps:"
echo "    git push origin main"
echo "    git push origin development"
echo "    git push --tags"
