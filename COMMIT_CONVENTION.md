# 📝 Git Commit Convention

Hướng dẫn và quy tắc commit message cho Movie Theater Master project để đảm bảo tính nhất quán và dễ tracking.

## 🎯 Commit Message Format

```
<type>(<scope>): <subject>

[optional body]

[optional footer]
```

### Examples:
```bash
feat(booking): add seat selection API endpoint
fix(database): resolve migration foreign key constraint issue
docs(readme): update quick start installation guide
chore(deps): upgrade typescript to version 5.2.2
```

## 📋 Commit Types

| Type | Mô tả | Khi nào sử dụng |
|------|-------|-----------------|
| **feat** | ✨ New feature | Thêm chức năng mới |
| **fix** | 🐛 Bug fix | Sửa lỗi existing functionality |
| **docs** | 📚 Documentation | Chỉ thay đổi documentation |
| **style** | 💄 Code style | Formatting, white-space, không ảnh hưởng logic |
| **refactor** | ♻️ Code refactoring | Không thêm feature cũng không fix bug |
| **test** | 🧪 Tests | Thêm hoặc sửa tests |
| **chore** | 🔧 Chores | Build process, auxiliary tools, dependencies |
| **perf** | ⚡ Performance | Cải thiện performance |
| **ci** | 👷 CI/CD | Changes to CI configuration files |
| **build** | 🔨 Build System | Changes to build system or dependencies |
| **revert** | ⏪ Revert | Revert previous commit |

## 🎯 Scopes (Phạm vi)

### Service Scopes
- **booking**: Booking service changes
- **payment**: Payment service changes  
- **notification**: Notification service changes
- **infra**: Infrastructure service changes

### Component Scopes  
- **database**: Database schema, migrations, seeders
- **api**: REST API endpoints, controllers
- **auth**: Authentication & authorization
- **config**: Configuration files, environment
- **docker**: Docker, docker-compose changes
- **docs**: Documentation changes

### General Scopes
- **deps**: Dependencies updates
- **security**: Security-related changes
- **performance**: Performance optimizations
- **ui**: User interface changes

## ✅ Good Commit Examples

```bash
# Features
feat(booking): implement seat reservation API with timeout
feat(payment): integrate VNPay payment gateway
feat(api): add movie search with genre filtering

# Bug fixes  
fix(database): resolve unique constraint violation in seats table
fix(booking): handle concurrent seat selection race condition
fix(auth): fix JWT token expiration validation

# Documentation
docs(database): add ERD diagram and relationship explanations
docs(api): update OpenAPI specification for booking endpoints
docs(readme): improve docker setup instructions

# Refactoring
refactor(booking): extract seat pricing logic into separate service
refactor(database): optimize query performance with proper indexes

# Chores
chore(deps): update NestJS to version 11.0.2
chore(docker): optimize image size and build time
chore(lint): fix ESLint warnings across all services

# Performance
perf(database): add database indexes for frequent queries
perf(api): implement Redis caching for movie data

# Tests
test(booking): add unit tests for seat selection logic
test(api): add integration tests for booking workflow
```

## ❌ Bad Commit Examples

```bash
# Too vague
fix: bug fix
update: changes
misc: stuff

# No scope when needed
feat: add new feature
fix: resolve issue

# Poor descriptions
fix(booking): fix
feat(api): implement
chore: update

# Too long subject
feat(booking): implement comprehensive seat selection system with real-time availability checking and automatic timeout handling for better user experience

# Wrong type
feat(docs): update readme  # Should be docs(readme)
fix(chore): update deps    # Should be chore(deps)
```

## 📏 Message Guidelines

### Subject Line (Required)
- **Length**: 50 characters or less
- **Format**: Lowercase, no period at end
- **Tense**: Imperative mood ("add" not "added" or "adds")
- **Language**: English only

### Body (Optional)
- **When to use**: For complex changes that need explanation
- **Format**: Wrap at 72 characters
- **Content**: Explain **what** and **why**, not **how**

### Footer (Optional)
- **Breaking Changes**: Start with `BREAKING CHANGE:`
- **Issue References**: `Closes #123`, `Fixes #456`
- **Co-authors**: `Co-authored-by: Name <email>`

## 🔧 Setup Tools

### 1. Commit Message Template
```bash
# Create commit template
git config commit.template .gitmessage

# Use template for commits
git commit  # Opens editor with template
```

### 2. Git Hooks (Pre-commit validation)
```bash
# Install commitizen globally
npm install -g commitizen cz-conventional-changelog

# Setup commitizen
echo '{ "path": "cz-conventional-changelog" }' > ~/.czrc

# Use commitizen for commits
git cz  # Interactive commit message builder
```

### 3. Commit Linting
```bash
# Install commitlint
npm install --save-dev @commitlint/cli @commitlint/config-conventional

# Setup commitlint hook
npx husky add .husky/commit-msg 'npx --no-install commitlint --edit "$1"'
```

## 📋 Commit Workflow

### Daily Development
```bash
# 1. Make changes
git add .

# 2. Use conventional commit
git commit -m "feat(booking): add seat selection validation logic"

# 3. Or use commitizen for guided experience
git cz
```

### Release Preparation
```bash
# Generate changelog from conventional commits
npm run changelog

# Create release commit
git commit -m "chore(release): bump version to 1.2.0"

# Tag release
git tag -a v1.2.0 -m "Release version 1.2.0"
```

## 🏷️ Branching & Commit Strategy

### Branch Naming Convention
```
feature/booking-seat-selection
fix/database-migration-error  
docs/api-documentation-update
chore/dependency-updates
hotfix/security-vulnerability
```

### Commit Frequency Guidelines
- **Small, focused commits** over large omnibus commits
- **Commit early, commit often** - don't let changes pile up
- **Atomic commits** - each commit should be a complete, logical unit
- **Squash commits** before merging to main for clean history

## 📊 Automation & Tooling

### Automatic Changelog Generation
```json
{
  "scripts": {
    "changelog": "conventional-changelog -p angular -i CHANGELOG.md -s",
    "release": "standard-version"
  }
}
```

### Pre-commit Hooks Setup
```bash
# Install husky for git hooks
npm install --save-dev husky

# Initialize husky
npx husky install

# Add pre-commit hook
npx husky add .husky/pre-commit "npm run lint && npm run test"

# Add commit-msg hook  
npx husky add .husky/commit-msg 'npx --no-install commitlint --edit "$1"'
```

## 🎯 Service-Specific Examples

### Booking Service
```bash
feat(booking): implement multi-seat selection with conflict resolution
fix(booking): resolve race condition in seat reservation
perf(booking): optimize seat availability query with database indexes
test(booking): add comprehensive tests for booking workflow
docs(booking): update API documentation with new endpoints
```

### Database Changes
```bash
feat(database): add booking history table with user relationships
fix(database): resolve foreign key constraint in showtimes migration
chore(database): update TypeORM to version 0.3.17
perf(database): add composite indexes for frequently queried columns
```

### Infrastructure  
```bash
feat(infra): add Redis container to docker-compose
fix(infra): resolve PostgreSQL connection timeout in docker
chore(infra): update base images to latest stable versions
ci(infra): add automated testing pipeline for docker builds
```

## 📈 Benefits của Convention

### For Developers
- **Consistency**: Mọi người follow same format
- **Clarity**: Dễ hiểu purpose của mỗi commit
- **Navigation**: Dễ tìm specific types of changes
- **Code Review**: Reviewers hiểu context nhanh hơn

### For Project Management
- **Automatic Changelogs**: Generate từ commit messages
- **Release Notes**: Tự động tạo từ conventional commits
- **Issue Tracking**: Link commits với issues/tickets
- **Analytics**: Track types of changes over time

### For CI/CD
- **Automated Versioning**: Semantic versioning từ commit types
- **Conditional Builds**: Trigger different pipelines based on commit type
- **Quality Gates**: Block commits không follow convention

---

**🎯 Remember**: Good commit messages are love letters to your future self!

**Adoption Strategy**:
1. Start with basic format (type + scope + subject)
2. Add tooling gradually (commitizen, commitlint)  
3. Enforce with pre-commit hooks
4. Generate changelogs automatically

**Next Steps**: Setup commitizen and commitlint cho automated enforcement!