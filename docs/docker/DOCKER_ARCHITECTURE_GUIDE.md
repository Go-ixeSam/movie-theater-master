# 🐳 Docker Architecture Guide - Movie Theater Booking System

## 📋 Mục lục
- [Tổng quan hệ thống](#tổng-quan-hệ-thống)
- [Tại sao chọn Docker?](#tại-sao-chọn-docker)
- [Kiến trúc Microservices](#kiến-trúc-microservices)
- [Chi tiết từng service](#chi-tiết-từng-service)
- [Network & Security](#network--security)
- [Data Persistence Strategy](#data-persistence-strategy)
- [Health Monitoring](#health-monitoring)
- [Production Readiness](#production-readiness)
- [Troubleshooting](#troubleshooting)

---

## 🎯 Tổng quan hệ thống

### Mục đích chính
Chuyển đổi từ việc chạy **single service** sang **full containerized environment** để:
- ✅ **Consistency**: Môi trường phát triển = production
- ✅ **Scalability**: Dễ dàng scale từng service riêng biệt  
- ✅ **Maintainability**: Quản lý dependencies và versions
- ✅ **Team Collaboration**: Developer mới chỉ cần `docker-compose up`

### Architecture Overview
```
┌─────────────────────────────────────────────────────────┐
│                 Docker Host                              │
│  ┌─────────────────────────────────────────────────────┐│
│  │           booking-network (bridge)                   ││
│  │                                                     ││
│  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐ ││
│  │  │  postgres   │  │  rabbitmq   │  │booking-service││
│  │  │  :5432      │  │  :5672      │  │  :3000      │ ││
│  │  └─────────────┘  └─────────────┘  └─────────────┘ ││
│  └─────────────────────────────────────────────────────┘│
│           │              │              │               │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────┐       │
│  │postgres-data│ │rabbitmq-data│ │  app logs   │       │
│  └─────────────┘ └─────────────┘ └─────────────┘       │
└─────────────────────────────────────────────────────────┘
        │              │              │
   localhost:5433  localhost:15672  localhost:3000
```

---

## 🤔 Tại sao chọn Docker?

### 1. **Environment Consistency**
**Vấn đề trước đây:**
- "It works on my machine" syndrome
- Dependencies conflict giữa projects
- Khó setup môi trường mới cho team members

**Giải pháp Docker:**
```yaml
# Mọi người đều có cùng một môi trường
postgres:15-alpine     # Exact PostgreSQL version
rabbitmq:3-management  # Exact RabbitMQ version  
node:20-alpine        # Exact Node.js version trong Dockerfile
```

### 2. **Simplified Setup Process**
**Trước đây (Manual Setup):**
```bash
# Cài PostgreSQL
# Cài RabbitMQ
# Cài Node.js
# Setup databases
# Configure connections
# Start services theo đúng thứ tự
# Debug connection issues...
```

**Bây giờ (Docker):**
```bash
docker-compose up -d  # DONE! 🎉
```

### 3. **Isolation & Resource Management**
- Mỗi service chạy trong container riêng biệt
- Không conflict ports với services khác trên máy
- Dễ dàng monitor resource usage
- Clean shutdown không để lại "zombie processes"

---

## 🏗️ Kiến trúc Microservices

### Tại sao tách thành 3 services?

#### **1. Database Layer (PostgreSQL)**
```yaml
postgres:
  image: postgres:15-alpine
  ports: ["5433:5432"]  # Tránh conflict với local PostgreSQL
```

**Lý do tách riêng:**
- **Data Persistence**: Database cần high availability
- **Resource Management**: DB thường cần nhiều RAM và storage
- **Backup Strategy**: Dễ backup/restore data riêng biệt
- **Scaling**: Có thể scale DB độc lập (read replicas, sharding)

#### **2. Message Queue Layer (RabbitMQ)**
```yaml
rabbitmq:
  image: rabbitmq:3-management-alpine
  ports: 
    - "5672:5672"   # AMQP protocol
    - "15672:15672" # Management UI
```

**Tại sao cần Message Queue:**
- **Asynchronous Processing**: Email notifications, payment processing
- **Decoupling**: Services không phụ thuộc trực tiếp vào nhau
- **Reliability**: Message persistence, retry mechanisms
- **Scalability**: Distribute workload across multiple workers

**Use cases trong booking system:**
- 📧 Send booking confirmation emails
- 💳 Process payments asynchronously  
- 📊 Generate reports
- 🔄 Sync data between services

#### **3. Application Layer (NestJS)**
```yaml
booking-service:
  build: ../booking-service
  depends_on:
    postgres: {condition: service_healthy}
    rabbitmq: {condition: service_healthy}
```

**Tại sao depends_on với health checks:**
- **Proper Startup Order**: App starts ONLY when DB & RabbitMQ ready
- **Avoid Connection Errors**: No more "database connection refused"
- **Graceful Degradation**: App can handle service unavailability

---

## 🔧 Chi tiết từng service

### 📊 PostgreSQL Configuration

```yaml
environment:
  POSTGRES_DB: movie_theater_booking
  POSTGRES_USER: postgres  
  POSTGRES_PASSWORD: postgres
  TZ: Asia/Ho_Chi_Minh
```

**Tại sao config này:**

1. **Database Name**: `movie_theater_booking`
   - Tự động tạo database khi container start lần đầu
   - App connect trực tiếp không cần create manual

2. **User/Password**: `postgres/postgres`
   - Simple cho development environment
   - **Production**: Nên dùng Docker secrets hoặc env files

3. **Timezone**: `Asia/Ho_Chi_Minh`
   - Đảm bảo timestamps đúng múi giờ VN
   - Quan trọng cho booking time calculations

4. **Port Mapping**: `5433:5432`
   - Host port 5433 tránh conflict với local PostgreSQL
   - Container port 5432 (standard PostgreSQL port)

**Volume Strategy:**
```yaml
volumes:
  - postgres_data:/var/lib/postgresql/data
  - ./init-scripts:/docker-entrypoint-initdb.d
```
- **postgres_data**: Persistent storage, data không mất khi restart
- **init-scripts**: Auto-run SQL scripts khi container start lần đầu

### 🐰 RabbitMQ Configuration

```yaml
environment:
  RABBITMQ_DEFAULT_VHOST: /
  TZ: Asia/Ho_Chi_Minh
```

**Tại sao chọn RabbitMQ:**
- **Reliability**: Message durability, acknowledgments
- **Routing**: Advanced routing với exchanges và queues
- **Management UI**: Dễ debug và monitor tại `localhost:15672`
- **Performance**: Handle thousands of messages/second

**Use cases cụ thể:**
```typescript
// Example: Booking confirmation workflow
@EventPattern('booking.created')
async handleBookingCreated(booking: BookingCreatedEvent) {
  // Send confirmation email
  await this.emailService.sendBookingConfirmation(booking);
  
  // Update seat availability
  await this.seatService.markSeatsAsBooked(booking.seatIds);
  
  // Process payment
  await this.paymentService.processPayment(booking.paymentInfo);
}
```

### 🚀 Booking Service Configuration

```yaml
environment:
  # Database Connection
  DB_HOST: postgres      # Service name (Docker DNS resolution)
  DB_PORT: 5432         # Internal container port
  
  # JWT Security
  JWT_SECRET: your-super-secret-jwt-key
  JWT_EXPIRES_IN: 1d
  
  # Message Queue
  RABBITMQ_URL: amqp://rabbitmq:5672
  
  # Application
  NODE_ENV: production
  API_VERSION: v1
```

**Tại sao config này:**

1. **DB_HOST: postgres**
   - Sử dụng service name thay vì IP
   - Docker tự động resolve IP thông qua internal DNS
   - Flexible khi container IP changes

2. **DB_PORT: 5432** 
   - Internal container port (NOT host port 5433)
   - Containers communicate qua internal network

3. **JWT Configuration**
   - Stateless authentication
   - **Security Note**: Production nên dùng random generated secrets

4. **RABBITMQ_URL: amqp://rabbitmq:5672**
   - Internal communication, no authentication needed trong development
   - Production: enable authentication và SSL

---

## 🌐 Network & Security

### Custom Network Strategy
```yaml
networks:
  movie-theater-network:
    driver: bridge
    name: booking-network
```

**Lợi ích của custom network:**

1. **Service Discovery**
   ```bash
   # Services có thể ping nhau bằng tên
   docker exec booking-service ping postgres     # ✅ Works
   docker exec booking-service ping rabbitmq    # ✅ Works
   ```

2. **Network Isolation**
   - Services chỉ accessible từ containers trong cùng network
   - External access chỉ qua exposed ports

3. **DNS Resolution**
   ```typescript
   // Trong booking-service code
   const dbConfig = {
     host: 'postgres',        // Resolved automatically
     port: 5432,             // Internal port
     database: 'movie_theater_booking'
   };
   ```

### Security Considerations

**Current Security Level: DEVELOPMENT**
```yaml
# ⚠️  Development settings - NOT production ready
POSTGRES_PASSWORD: postgres           # Plain text password
RABBITMQ_DEFAULT_USER: (none)         # No authentication  
JWT_SECRET: your-super-secret-jwt-key # Hardcoded secret
```

**Production Security Improvements:**
```yaml
# 🔒 Production recommendations
secrets:
  db_password:
    file: ./secrets/db_password.txt
  jwt_secret:
    file: ./secrets/jwt_secret.txt
    
environment:
  POSTGRES_PASSWORD_FILE: /run/secrets/db_password
  JWT_SECRET_FILE: /run/secrets/jwt_secret
  
  # RabbitMQ authentication
  RABBITMQ_DEFAULT_USER: booking_user
  RABBITMQ_DEFAULT_PASS_FILE: /run/secrets/rabbitmq_password
```

---

## 💾 Data Persistence Strategy

### Volume Management Philosophy

```yaml
volumes:
  postgres_data:
    name: postgres-data
  rabbitmq_data:  
    name: rabbitmq-data
```

**Tại sao dùng Named Volumes:**

1. **Data Persistence**
   ```bash
   # Data survives container lifecycle
   docker-compose down    # Containers deleted
   docker-compose up      # Data still there! 🎉
   ```

2. **Performance Benefits**
   - Faster than bind mounts
   - Optimized for Docker storage drivers
   - Better for databases

3. **Backup Strategy**
   ```bash
   # Easy backup
   docker run --rm \
     -v postgres-data:/data \
     -v $(pwd):/backup \
     alpine tar czf /backup/postgres-backup.tar.gz -C /data .
   ```

### Application Logs Strategy
```yaml
volumes:
  - ../booking-service/logs:/app/logs
```

**Bind Mount cho logs:**
- Logs accessible từ host machine
- Easy debugging và monitoring
- Log rotation tools có thể access

---

## ⚕️ Health Monitoring

### Multi-layer Health Checks

#### **1. Database Health**
```yaml
healthcheck:
  test: ["CMD-SHELL", "pg_isready -U postgres -d movie_theater_booking"]
  interval: 10s
  timeout: 5s
  retries: 5
```

**Ý nghĩa:**
- `pg_isready`: PostgreSQL built-in health check command
- Kiểm tra cả connection và database existence
- **interval: 10s**: Frequent checks để detect issues sớm
- **retries: 5**: Tolerant với temporary network glitches

#### **2. RabbitMQ Health**  
```yaml
healthcheck:
  test: rabbitmq-diagnostics -q ping
  interval: 30s
  timeout: 30s
  retries: 3
```

**Tại sao config khác với PostgreSQL:**
- **interval: 30s**: RabbitMQ slower startup, ít frequent checks
- **timeout: 30s**: RabbitMQ health check có thể mất time hơn
- `rabbitmq-diagnostics`: Built-in cluster health verification

#### **3. Application Health**
```yaml
healthcheck:
  test: ["CMD", "wget", "--quiet", "--tries=1", "--spider", 
         "http://localhost:3000/api/v1/health"]
  interval: 30s
  timeout: 10s  
  retries: 3
```

**End-to-end Health Check:**
- Kiểm tra HTTP endpoint functionality
- Đảm bảo app đã khởi động và ready serve requests
- `/api/v1/health` endpoint return comprehensive status:

```json
{
  "status": "ok",
  "timestamp": "2025-10-10T03:10:20.277Z",
  "service": "booking-service", 
  "version": "1.0.0",
  "uptime": 121.925139197,
  "environment": "production",
  "database": "connected",
  "messageQueue": "connected"
}
```

### Health Check Dependencies
```yaml
depends_on:
  postgres:
    condition: service_healthy    # Wait for DB health
  rabbitmq:
    condition: service_healthy    # Wait for RabbitMQ health
```

**Startup Flow:**
1. 🟡 PostgreSQL starting → 🟢 PostgreSQL healthy
2. 🟡 RabbitMQ starting → 🟢 RabbitMQ healthy  
3. 🟡 Booking Service starting → 🟢 All services ready

---

## 🚀 Production Readiness

### Current State: Development Optimized
- Fast startup times
- Easy debugging 
- Minimal security (for convenience)
- Simplified configuration

### Production Migration Path

#### **1. Environment Configuration**
```yaml
# .env.production
NODE_ENV=production
DB_HOST=prod-postgres-cluster
DB_PORT=5432
JWT_SECRET=${JWT_SECRET_FROM_VAULT}
REDIS_URL=redis://prod-redis-cluster:6379
```

#### **2. Multi-stage Dockerfile Optimization**
```dockerfile
# Production optimizations already implemented
FROM node:20-alpine AS builder
COPY package*.json ./
RUN npm ci                    # Exact versions from lock file

FROM node:20-alpine AS production  
RUN addgroup -g 1001 -S nodejs && \
    adduser -S nextjs -u 1001    # Security: non-root user
COPY --from=builder --chown=nextjs:nodejs /app/dist ./dist
USER nextjs                      # Run as non-root
```

#### **3. Security Enhancements**
```yaml
# Production security
secrets:
  db_password:
  jwt_secret:
  rabbitmq_password:

networks:
  frontend:
    driver: bridge
  backend:
    driver: bridge
    internal: true    # No external access
    
services:
  booking-service:
    networks:
      - frontend      # Can receive external traffic
      - backend       # Can access DB/RabbitMQ
  
  postgres:
    networks:
      - backend       # Internal only
```

#### **4. Monitoring & Observability**
```yaml
# Add monitoring stack
services:
  prometheus:
    image: prom/prometheus
  grafana:
    image: grafana/grafana
  loki:
    image: grafana/loki
    
  booking-service:
    environment:
      PROMETHEUS_ENABLED: true
      LOG_LEVEL: info
      TRACING_ENABLED: true
```

### Scalability Considerations

#### **Horizontal Scaling**
```yaml
# Scale booking service
docker-compose up -d --scale booking-service=3

# Load balancer
nginx:
  image: nginx:alpine
  volumes:
    - ./nginx.conf:/etc/nginx/nginx.conf
  depends_on:
    - booking-service
```

#### **Database Scaling**
```yaml
# Read replicas
postgres-primary:
  image: postgres:15-alpine
  environment:
    POSTGRES_REPLICATION_MODE: master
    
postgres-replica:
  image: postgres:15-alpine  
  environment:
    POSTGRES_REPLICATION_MODE: slave
    POSTGRES_MASTER_SERVICE: postgres-primary
```

---

## 🐛 Troubleshooting

### Common Issues & Solutions

#### **1. Service Won't Start**
```bash
# Check logs
docker-compose logs postgres
docker-compose logs rabbitmq  
docker-compose logs booking-service

# Check health status
docker-compose ps
```

#### **2. Database Connection Issues**
```bash
# Test connectivity
docker exec booking-service ping postgres

# Check environment variables
docker exec booking-service printenv | grep DB_

# Manual connection test
docker exec -it postgres psql -U postgres -d movie_theater_booking
```

#### **3. Port Conflicts**
```bash
# Check what's using port
netstat -an | findstr 5433   # Windows
lsof -i :5433               # macOS/Linux

# Change port in docker-compose.yml if needed
ports:
  - "5434:5432"  # Use different host port
```

#### **4. Volume Permissions**
```bash
# Check volume mounts
docker volume ls
docker volume inspect postgres-data

# Fix permissions (if needed)
docker exec -it postgres chown -R postgres:postgres /var/lib/postgresql/data
```

### Performance Monitoring

#### **Resource Usage**
```bash
# Monitor resource usage
docker stats

# Specific container
docker stats booking-service postgres rabbitmq
```

#### **Health Check Status**
```bash
# Detailed health info
docker inspect booking-service | grep -A 10 Health

# Watch health status
watch 'docker-compose ps'
```

---

## 🎯 Kết luận

### Tại sao setup Docker như vậy?

1. **🚀 Developer Experience**
   - One-command setup: `docker-compose up -d`
   - Consistent environments across team
   - Easy onboarding cho developers mới

2. **🏗️ Scalable Architecture** 
   - Microservices ready for growth
   - Independent scaling của từng component
   - Clean separation of concerns

3. **🔒 Production Ready Foundation**
   - Health monitoring đã có
   - Data persistence đã setup
   - Security framework ready for hardening

4. **🛠️ Maintainable & Debuggable**
   - Clear service boundaries
   - Comprehensive logging
   - Easy troubleshooting với Docker tools

### Next Steps for Production

- [ ] Implement Docker Secrets
- [ ] Add monitoring stack (Prometheus/Grafana)  
- [ ] Setup CI/CD pipeline
- [ ] Add backup automation
- [ ] Implement blue-green deployment
- [ ] Add SSL/TLS termination
- [ ] Setup centralized logging

**Kết quả cuối cùng: Một hệ thống robust, scalable, và maintainable từ development đến production! 🎉**

---

## 📚 Resources

- [Docker Compose Documentation](https://docs.docker.com/compose/)
- [PostgreSQL Docker Hub](https://hub.docker.com/_/postgres)
- [RabbitMQ Docker Hub](https://hub.docker.com/_/rabbitmq)
- [NestJS Documentation](https://nestjs.com/)
- [Docker Best Practices](https://docs.docker.com/develop/best-practices/)