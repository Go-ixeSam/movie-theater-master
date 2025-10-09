# 🎬 Movie Theater Master

**Microservices Architecture** cho hệ thống đặt vé xem phim sử dụng NestJS, TypeORM, PostgreSQL và RabbitMQ.

## 📊 Quick Overview

| Service | Status | Tech Stack | Progress |
|---------|--------|------------|----------|
| 🎫 [Booking Service](./booking-service/) | ✅ Complete | NestJS + TypeORM + PostgreSQL | 100% |
| 🐳 [Infra Service](./infra-service/) | ✅ Functional | Docker Compose | 85% |
| 💳 [Payment Service](./payment-service/) | 🔄 Planned | TBD | 15% |
| 📧 [Notification Service](./notification-service/) | 🔄 Planned | TBD | 15% |

## 🚀 Quick Start

### Prerequisites
- Node.js v18+
- Docker & Docker Compose
- PostgreSQL (or use Docker)

### Run the System
```bash
# 1. Start infrastructure
cd infra-service
docker compose up -d

# 2. Setup booking service database
cd ../booking-service
npm install
npm run migration:run
npm run seed:run

# 3. Start booking service
npm run start:dev
```

### Access Points
- **Booking API**: http://localhost:3000
- **PostgreSQL**: localhost:5433 (user: postgres, pass: postgres)
- **RabbitMQ Management**: http://localhost:15672 (guest/guest)

## 📚 Documentation

### 📋 Project Overview
- **[PROJECT_ANALYSIS.md](./PROJECT_ANALYSIS.md)** - Comprehensive project analysis & roadmap

### 🗄️ Database Documentation  
- **[Database Setup](./booking-service/docs/database/MIGRATION_GUIDE.md)** - Migration & setup guide
- **[Sample Data](./booking-service/docs/database/SEEDING_RESULTS.md)** - 208 records với pricing info
- **[ERD & Relationships](./booking-service/docs/database/DATABASE_RELATIONSHIPS.md)** - Database design deep dive

### 📝 Development Guidelines
- **[COMMIT_CONVENTION.md](./COMMIT_CONVENTION.md)** - Git commit message standards & tooling
- **[GIT_QUICK_REFERENCE.md](./GIT_QUICK_REFERENCE.md)** - Quick reference for daily use

## 🎯 Architecture

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│  Booking Service│    │ Payment Service │    │Notification Svc │
│   (NestJS)      │◄──►│   (Planned)     │◄──►│   (Planned)     │
│   Port: 3000    │    │   Port: 3001    │    │   Port: 3002    │
└─────────┬───────┘    └─────────┬───────┘    └─────────┬───────┘
          │                      │                      │
          └──────────────────────┼──────────────────────┘
                                 │
                    ┌─────────────────┐    ┌─────────────────┐
                    │    RabbitMQ     │    │   PostgreSQL    │
                    │   Port: 5672    │    │   Port: 5433    │
                    │ Management:15672│    │   Multi-service │
                    └─────────────────┘    └─────────────────┘
```

## 🎬 Business Features

### Current (Booking Service)
- ✅ **User Management** - Authentication ready với hashed passwords
- ✅ **Movie Catalog** - 3 sample movies với full metadata  
- ✅ **Cinema Management** - 2 cinemas với multiple screens
- ✅ **Seat Booking** - 192 seats với pricing tiers (Regular/VIP/Couple)
- ✅ **Showtime Scheduling** - 6 sample showtimes
- ✅ **Complex Pricing** - Base price + seat premiums (180k-250k VND)

### Planned (Other Services)
- 🔄 **Payment Processing** - VNPay, Momo, ZaloPay integration
- 🔄 **Notifications** - Email/SMS confirmations
- 🔄 **Real-time Updates** - WebSocket cho seat availability
- 🔄 **Admin Dashboard** - Cinema management interface

## 💻 Development

### Booking Service (Ready for API Development)
```bash
cd booking-service

# Database operations
npm run migration:run      # Create tables
npm run seed:run          # Insert sample data
npm run migration:revert  # Rollback last migration

# Development
npm run start:dev         # Hot reload development
npm run build            # Production build
npm run test             # Run tests
```

### Adding New Services
1. Create service repository
2. Add to `.gitmodules`  
3. Update `infra-service/docker-compose.yml`
4. Configure RabbitMQ event integration

## 📈 Next Steps

### Immediate (Priority 1)
1. **Build Booking REST APIs** - CRUD operations cho movies, bookings, seats
2. **Add Authentication** - JWT middleware cho protected routes  
3. **Implement Payment Service** - Basic VNPay integration
4. **Setup Event System** - RabbitMQ producers và consumers

### Short-term (Priority 2)
1. **Notification Service** - Email confirmations
2. **Admin APIs** - Cinema management endpoints
3. **Real-time Features** - WebSocket integration
4. **Comprehensive Testing** - Unit + Integration tests

### Long-term (Priority 3)
1. **Frontend Applications** - React admin + React Native mobile
2. **Advanced Features** - Analytics, loyalty programs, AI recommendations
3. **Production Deployment** - Kubernetes, monitoring, CI/CD
4. **Scale & Optimize** - Caching, load balancing, multi-region

## 🎯 Business Model

### Revenue Streams
- **Commission-based**: 3-5% từ mỗi vé bán
- **Premium Features**: Advanced analytics, marketing tools
- **White-label**: Licensing cho cinema chains

### Target Market
- **Primary**: Independent cinemas (easier partnerships)
- **Secondary**: Regional cinema chains  
- **Tertiary**: Event venues, auditoriums

## 🏆 Competitive Advantages

- ✅ **Modern Architecture** - Microservices vs legacy monoliths
- ✅ **Flexible Pricing** - Complex seat types và dynamic pricing
- ✅ **Real-time Ready** - WebSocket architecture prepared  
- ✅ **API-first Design** - Easy third-party integrations
- ✅ **Cloud Native** - Kubernetes và container ready

## 📞 Support & Contributing

### Getting Help
1. Check [Project Analysis](./PROJECT_ANALYSIS.md) cho comprehensive overview
2. Review service-specific README files
3. Check documentation trong `booking-service/docs/`

### Repository Management
```bash
# Clone với submodules
git clone --recursive https://github.com/Go-ixeSam/movie-theater-master.git

# Update submodules
git submodule update --remote --merge

# Add new submodule
git submodule add <repo-url> <service-name>
```

---

**🎬 Ready to revolutionize cinema booking experience!**

**Maintainer**: Go-ixeSam  
**Last Updated**: October 9, 2025  
**License**: Private Repository  
**Status**: MVP Development Phase