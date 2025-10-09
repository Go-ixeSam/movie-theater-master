#!/bin/bash

# 🚀 Movie Theater Master - Git Setup Script
# This script sets up commit conventions and tooling

echo "🎬 Setting up Movie Theater Master Git Convention..."

# 1. Install dependencies
echo "📦 Installing commit tooling dependencies..."
npm install

# 2. Setup git commit template
echo "📝 Setting up git commit message template..."
git config commit.template configs/.gitmessage

# 3. Setup husky hooks
echo "🪝 Setting up git hooks with husky..."
npx husky install

# Create commit-msg hook for commitlint
npx husky add .husky/commit-msg 'npx --no-install commitlint --config configs/commitlint.config.js --edit "$1"'

# Create pre-commit hook for linting
npx husky add .husky/pre-commit 'echo "🔍 Running pre-commit checks..." && npm run validate-commits'

# 4. Setup commitizen as default
echo "⚡ Setting up commitizen..."
git config --global alias.cz '!git-cz'

echo ""
echo "✅ Setup completed successfully!"
echo ""
echo "📋 Available commands:"
echo "  npm run commit          - Interactive commit with commitizen"
echo "  git cz                  - Same as above (global alias)"  
echo "  npm run changelog       - Generate changelog from commits"
echo "  npm run release         - Create tagged release"
echo "  npm run lint-commit     - Validate last commit message"
echo ""
echo "🎯 Example commits:"
echo "  feat(booking): add seat selection API endpoint"
echo "  fix(database): resolve migration foreign key constraint"
echo "  docs(readme): update quick start guide"
echo "  chore(deps): upgrade typescript to 5.2.2"
echo ""
echo "🚀 Ready to make your first conventional commit!"
echo "   Run: npm run commit"