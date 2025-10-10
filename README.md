# 🎬 Movie Theater Master

> **Microservices Architecture for Movie Theater Booking System**

A modern, scalable movie theater booking system built with microservices architecture using NestJS, TypeORM, PostgreSQL, and RabbitMQ.

## 🏗️ Architecture Overview

This system consists of multiple microservices, each handling specific business domains:

- **`booking-service`** - Core booking logic, seat management, and reservations
- **`payment-service`** - Payment processing and transaction management  
- **`notification-service`** - Email, SMS, and push notification system
- **`infra-service`** - Docker Compose setup and infrastructure management

## 🚀 Quick Start

### Prerequisites
- Node.js 18+ and npm 9+
- Docker and Docker Compose
- Git

### 1. Clone and Setup
```bash
git clone --recursive https://github.com/Go-ixeSam/movie-theater-master.git
cd movie-theater-master

# Install dependencies and setup Git conventions
npm install
./scripts/setup-git.bat  # Windows
# or ./scripts/setup-git.sh  # Linux/macOS
```

### 2. Infrastructure Setup
```bash
cd infra-service
npm run up  # Start PostgreSQL, RabbitMQ, and services
```

### 3. Database Setup (Booking Service)
```bash
cd ../booking-service
npm install
npm run migration:run
npm run seed:run
```

## 📚 Documentation

### 📁 **[Complete Documentation Hub](docs/README.md)** - Tổng hợp tất cả tài liệu

### 🐳 **Docker & Infrastructure**
- [**Docker Documentation**](docs/docker/) - Complete Docker setup guide
- [**Health Checks Guide**](docs/docker/health-checks/) - Health monitoring & debugging

### 📁 **Project Documentation**
- [**Project Analysis**](docs/project/PROJECT_ANALYSIS.md) - Comprehensive system analysis and architecture decisions

### 🔧 **Git & Development**
- [**Commit Conventions**](docs/git/COMMIT_CONVENTION.md) - Conventional commits setup and guidelines
- [**Git Quick Reference**](docs/git/GIT_QUICK_REFERENCE.md) - Essential Git commands and workflows

### 🗄️ **Database Documentation**
- [**Database Setup Guide**](booking-service/docs/database/MIGRATION_GUIDE.md) - Migration and seeding instructions
- [**Database Relationships**](booking-service/docs/database/DATABASE_RELATIONSHIPS.md) - Entity relationships and schema design
- [**Seeding Results**](booking-service/docs/database/SEEDING_RESULTS.md) - Sample data and statistics

## 🛠️ Available Commands

### Development
```bash
npm run commit          # Interactive commit with conventional format
npm run changelog       # Generate changelog from commits
npm run release         # Create tagged release
```

### Infrastructure (infra-service/)
```bash
npm run up             # Start all services with Docker Compose
npm run down           # Stop and remove all containers
npm run logs           # View all service logs
npm run restart        # Restart all services
```

### Database (booking-service/)
```bash
npm run migration:generate  # Generate new migration
npm run migration:run      # Run pending migrations
npm run migration:revert   # Revert last migration
npm run seed:run          # Run database seeding
```

## 🏢 Services

| Service | Port | Status | Description |
|---------|------|--------|-------------|
| **booking-service** | 3000 | ✅ Ready | Booking API with TypeORM + PostgreSQL |
| **payment-service** | 3001 | 🚧 Planned | Payment processing service |
| **notification-service** | 3002 | 🚧 Planned | Notification delivery service |
| **PostgreSQL** | 5433 | ✅ Ready | Primary database |
| **RabbitMQ** | 5672, 15672 | ✅ Ready | Message broker + Management UI |

## 🗂️ Project Structure

```
movie-theater-master/
├── 📁 booking-service/          # Core booking microservice
├── 📁 payment-service/          # Payment processing (planned)
├── 📁 notification-service/     # Notification system (planned)
├── 📁 infra-service/           # Docker infrastructure
├── 📁 docs/                    # Project documentation
│   ├── 📁 git/                 # Git conventions & references
│   └── 📁 project/             # Project analysis & specs
├── 📁 scripts/                 # Setup and utility scripts
├── 📁 configs/                 # Configuration files
└── 📄 package.json             # Root workspace configuration
```

## 🤝 Contributing

We follow [Conventional Commits](https://www.conventionalcommits.org/) for consistent commit messages:

```bash
feat(booking): add seat selection API endpoint
fix(database): resolve migration foreign key constraint  
docs(readme): update quick start guide
chore(deps): upgrade typescript to 5.2.2
```

Use `npm run commit` for interactive commit creation with proper formatting.

## 📊 Current Status

- ✅ **Database Schema**: Complete with 8 entities and relationships
- ✅ **Sample Data**: 208 records across all entities  
- ✅ **Infrastructure**: Docker Compose setup ready
- ✅ **Git Workflow**: Conventional commits and automation
- 🚧 **API Development**: In progress
- 🚧 **Payment Integration**: Planned
- 🚧 **Notification System**: Planned

## 📄 License

This project is licensed under UNLICENSED - see the package.json for details.

---

**Built with ❤️ using NestJS, TypeORM, PostgreSQL, and Docker**