@echo off
echo 🎬 Setting up Movie Theater Master Git Convention...

REM 1. Install dependencies
echo 📦 Installing commit tooling dependencies...
call npm install

REM 2. Setup git commit template  
echo 📝 Setting up git commit message template...
git config commit.template configs/.gitmessage

REM 3. Setup husky hooks
echo 🪝 Setting up git hooks with husky...
call npx husky install

REM Create commit-msg hook for commitlint
call npx husky add .husky/commit-msg "npx --no-install commitlint --config configs/commitlint.config.js --edit \"$1\""

REM Create pre-commit hook for validation
call npx husky add .husky/pre-commit "echo 🔍 Running pre-commit checks... && npm run validate-commits"

REM 4. Setup commitizen as default
echo ⚡ Setting up commitizen...
git config --global alias.cz "!git-cz"

echo.
echo ✅ Setup completed successfully!
echo.
echo 📋 Available commands:
echo   npm run commit          - Interactive commit with commitizen
echo   git cz                  - Same as above (global alias)
echo   npm run changelog       - Generate changelog from commits  
echo   npm run release         - Create tagged release
echo   npm run lint-commit     - Validate last commit message
echo.
echo 🎯 Example commits:
echo   feat(booking): add seat selection API endpoint
echo   fix(database): resolve migration foreign key constraint
echo   docs(readme): update quick start guide
echo   chore(deps): upgrade typescript to 5.2.2
echo.
echo 🚀 Ready to make your first conventional commit!
echo    Run: npm run commit

pause