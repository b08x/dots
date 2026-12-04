#!/bin/bash
# Complete feature development workflow example

set -e

echo "=== Git Flow Feature Workflow Example ==="
echo

# Start feature
echo "1. Starting feature: user-dashboard"
git flow feature start user-dashboard

# Simulate development work
echo "2. Creating dashboard component..."
mkdir -p src/components
cat > src/components/Dashboard.jsx <<'EOF'
import React from 'react';

export default function Dashboard({ user }) {
  return (
    <div className="dashboard">
      <h1>Welcome, {user.name}</h1>
      <div className="stats">
        {/* Dashboard content */}
      </div>
    </div>
  );
}
EOF

git add src/components/Dashboard.jsx
git commit -m "Add dashboard component structure"

echo "3. Adding dashboard styles..."
cat > src/components/Dashboard.css <<'EOF'
.dashboard {
  padding: 2rem;
  max-width: 1200px;
  margin: 0 auto;
}

.stats {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(250px, 1fr));
  gap: 1rem;
}
EOF

git add src/components/Dashboard.css
git commit -m "Add dashboard styles"

echo "4. Running tests..."
# npm test  # Uncomment in real workflow

echo "5. Finishing feature..."
git flow feature finish user-dashboard

echo
echo "✓ Feature completed and merged to development"
echo "  Next step: git push origin development"
