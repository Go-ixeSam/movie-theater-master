# 📝 Git Commit Quick Reference

## 🚀 Quick Commands

```bash
# Interactive commit (recommended)
npm run commit
# or  
git cz

# Traditional commit with validation
git commit -m "feat(booking): add seat selection API"

# Generate changelog
npm run changelog

# Create release
npm run release
```

## 📋 Commit Format

```
<type>(<scope>): <subject>

[optional body]

[optional footer]
```

## 🏷️ Types

| Type | Emoji | Description |
|------|-------|-------------|
| `feat` | ✨ | New feature |
| `fix` | 🐛 | Bug fix |
| `docs` | 📚 | Documentation |
| `style` | 💄 | Code formatting |
| `refactor` | ♻️ | Code refactoring |
| `test` | 🧪 | Tests |
| `chore` | 🔧 | Maintenance |
| `perf` | ⚡ | Performance |
| `ci` | 👷 | CI/CD |
| `build` | 🔨 | Build system |
| `revert` | ⏪ | Revert commit |

## 🎯 Scopes

### Services
- `booking` - Booking service
- `payment` - Payment service  
- `notification` - Notification service
- `infra` - Infrastructure

### Components
- `database` - DB schema/migrations
- `api` - REST endpoints
- `auth` - Authentication
- `config` - Configuration
- `docker` - Container changes
- `docs` - Documentation
- `deps` - Dependencies

## ✅ Good Examples

```bash
feat(booking): implement seat reservation with timeout
fix(database): resolve unique constraint in seats table  
docs(api): add OpenAPI specification for bookings
chore(deps): update NestJS to version 11.0.2
perf(database): add indexes for seat availability queries
test(booking): add unit tests for pricing logic
refactor(auth): extract JWT validation to middleware
```

## ❌ Bad Examples

```bash
# Too vague
fix: bug fix
update: stuff
misc: changes

# Missing scope
feat: add feature
fix: resolve issue

# Too long (>50 chars)
feat(booking): implement comprehensive seat selection system with timeout

# Wrong type/scope
feat(docs): update readme  # Should be docs(readme)
fix(chore): update deps    # Should be chore(deps)
```

## 🛠️ Setup (One-time)

```bash
# Windows
./setup-git.bat

# Linux/Mac  
./setup-git.sh

# Manual setup
npm install
git config commit.template .gitmessage
npx husky install
```

## 📊 Workflow

1. **Make changes**
2. **Stage files**: `git add .`
3. **Commit**: `npm run commit` (interactive) or `git commit -m "..."`
4. **Push**: `git push`

## 🎯 Pro Tips

- **Keep commits atomic** - one logical change per commit
- **Use imperative mood** - "add" not "added" or "adds"
- **Reference issues** in footer: `Closes #123`
- **Mark breaking changes**: `BREAKING CHANGE:` in footer
- **Use body for complex changes** - explain what and why

---

**Remember**: Good commits = Happy team! 🎉