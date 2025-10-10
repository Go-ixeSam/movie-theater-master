# 🩺 Tại Sao Cần Health Check Trong Docker?

## 🤔 Vấn đề: Container "Running" ≠ Service "Ready"

### Ví dụ thực tế:

```bash
$ docker ps
CONTAINER ID   STATUS
abc123        Up 2 seconds    # Container đang chạy
```

**Nhưng thực tế bên trong container:**
```bash
# PostgreSQL container
[LOG] Starting PostgreSQL server...
[LOG] Loading configuration files...
[LOG] Initializing database cluster...
[LOG] Starting background writer...
[LOG] Ready to accept connections  ← 🎯 MỚI sẵn sàng!
```

**⏰ Thời gian khởi động thực tế:**
- Container start: 1 giây
- PostgreSQL ready: 10-30 giây
- **Gap time: 9-29 giây application sẽ lỗi!**

---

## 💥 Chuyện gì xảy ra KHÔNG có Health Check?

### Scenario 1: Database chưa sẵn sàng

```bash
# 1. Docker start containers
$ docker-compose up -d
[+] Container postgres        Started 1s
[+] Container rabbitmq        Started 1s  
[+] Container booking-service Started 1s

# 2. Booking service cố kết nối ngay lập tức
[booking-service] Connecting to postgres:5432...
[booking-service] ❌ Error: Connection refused
[booking-service] ❌ Error: Connection refused
[booking-service] ❌ Error: Connection refused
[booking-service] 💀 Application crashed!
```

### Scenario 2: Service restart loop

```javascript
// Trong NestJS application
@Injectable()
export class DatabaseService {
  async onModuleInit() {
    try {
      await this.dataSource.initialize(); // Fail nếu DB chưa ready
    } catch (error) {
      console.error('Database connection failed:', error);
      process.exit(1); // App tự kill
    }
  }
}
```

**Kết quả:**
```bash
[booking-service] Database connection failed
[booking-service] Exited with code 1
[booking-service] Restarting... (attempt 1)
[booking-service] Database connection failed  
[booking-service] Exited with code 1
[booking-service] Restarting... (attempt 2)
# Lặp vô tận cho đến khi DB ready! 😵‍💫
```

---

## ✅ Giải pháp: Health Check

### 1. PostgreSQL Health Check

```yaml
postgres:
  healthcheck:
    test: ["CMD-SHELL", "pg_isready -U postgres -d movie_theater_booking"]
    interval: 10s
    timeout: 5s
    retries: 5
```

**`pg_isready` làm gì:**
```bash
# Bên trong PostgreSQL container
$ pg_isready -U postgres -d movie_theater_booking

# Nếu PostgreSQL chưa sẵn sàng:
pg_isready: rejecting connections  # Exit code: 2 (unhealthy)

# Nếu PostgreSQL sẵn sàng:
pg_isready: accepting connections  # Exit code: 0 (healthy)
```

### 2. Booking Service Dependencies

```yaml
booking-service:
  depends_on:
    postgres:
      condition: service_healthy  # Chờ postgres healthy
    rabbitmq:
      condition: service_healthy  # Chờ rabbitmq healthy
```

**Timeline với Health Check:**
```bash
T=0s:  [postgres] Container started
T=5s:  [postgres] Health check: ❌ NOT READY
T=10s: [postgres] Health check: ❌ NOT READY  
T=15s: [postgres] Health check: ✅ HEALTHY
       [rabbitmq] Container started
T=20s: [rabbitmq] Health check: ❌ NOT READY
T=25s: [rabbitmq] Health check: ✅ HEALTHY
       [booking-service] NOW starts safely! 🎉
```

---

## 🎯 Health Check Types & Use Cases

### 1. Database Health Check

**Kiểm tra gì:**
- ✅ Database process đang chạy
- ✅ Database accept connections  
- ✅ Specific database tồn tại
- ✅ User permissions OK

```yaml
# PostgreSQL
test: ["CMD-SHELL", "pg_isready -U postgres -d movie_theater_booking"]

# MySQL  
test: ["CMD", "mysqladmin", "ping", "-h", "localhost"]

# MongoDB
test: ["CMD", "mongo", "--eval", "db.adminCommand('ismaster')"]
```

### 2. Message Queue Health Check

**RabbitMQ kiểm tra:**
- ✅ RabbitMQ server running
- ✅ Management plugin loaded
- ✅ Default vhost accessible
- ✅ Memory/disk space OK

```yaml
rabbitmq:
  healthcheck:
    test: rabbitmq-diagnostics -q ping
    interval: 30s
    timeout: 30s
    retries: 3
```

**Lệnh `rabbitmq-diagnostics -q ping` kiểm tra:**
```bash
# Healthy response:
Ping succeeded  # Exit code: 0

# Unhealthy responses:  
Error: unable to perform an operation on node rabbit@hostname
# Exit code: 1
```

### 3. Application Health Check

**NestJS Application kiểm tra:**
- ✅ HTTP server responding
- ✅ Database connection active
- ✅ External services reachable
- ✅ Memory/CPU trong giới hạn

```yaml
booking-service:
  healthcheck:
    test: ["CMD", "wget", "--quiet", "--tries=1", "--spider", 
           "http://localhost:3000/api/v1/health"]
```

**Custom Health Endpoint:**
```typescript
@Controller()
export class AppController {
  @Get('health')
  async getHealthCheck() {
    return {
      status: 'ok',
      timestamp: new Date().toISOString(),
      service: 'booking-service',
      checks: {
        database: await this.checkDatabase(),      // ✅ DB connection
        messageQueue: await this.checkRabbitMQ(), // ✅ RabbitMQ connection  
        memory: process.memoryUsage(),            // ✅ Memory usage
        uptime: process.uptime()                  // ✅ Uptime
      }
    };
  }
  
  private async checkDatabase() {
    try {
      await this.dataSource.query('SELECT 1');
      return { status: 'healthy', latency: '5ms' };
    } catch (error) {
      return { status: 'unhealthy', error: error.message };
    }
  }
}
```

---

## ⚠️ Health Check Parameters Explained

### Interval (Tần suất kiểm tra)

```yaml
interval: 10s    # Kiểm tra mỗi 10 giây
```

**Chọn interval phù hợp:**
- **Database: 10-30s** (stable services)
- **Web API: 30s** (avoid overhead)  
- **Critical services: 5s** (fast detection)

### Timeout (Thời gian chờ)

```yaml
timeout: 5s      # Timeout sau 5 giây
```

**Ý nghĩa:**
- Health check command phải complete trong 5s
- Nếu > 5s → coi như unhealthy
- **Database: 5-10s** (queries có thể chậm)
- **HTTP API: 3-5s** (network calls)

### Retries (Số lần thử lại)

```yaml
retries: 5       # Cho phép fail 5 lần liên tiếp
```

**Tại sao cần retries:**
- **Tránh false positives**: Network blips, temporary load
- **Graceful degradation**: Cho service cơ hội recover
- **Stability**: Không restart container vì 1 lần fail ngẫu nhiên

**Timeline example:**
```bash
T=0s:  Health check ❌ (1/5 failures)
T=10s: Health check ❌ (2/5 failures)  
T=20s: Health check ❌ (3/5 failures)
T=30s: Health check ❌ (4/5 failures)
T=40s: Health check ❌ (5/5 failures) → Container marked UNHEALTHY
T=50s: Health check ✅ → Container back to HEALTHY
```

---

## 🚀 Advanced Health Check Strategies

### 1. Startup Probes (Khởi động ban đầu)

```yaml
# Cho services khởi động chậm
healthcheck:
  test: ["CMD", "curl", "-f", "http://localhost:3000/startup"]
  interval: 5s
  timeout: 3s
  retries: 30        # Cho phép 150s để start (30 * 5s)
  start_period: 60s  # Không tính failures trong 60s đầu
```

### 2. Multi-layer Health Checks

```typescript
// Comprehensive health endpoint
@Get('health')
async fullHealthCheck() {
  const checks = await Promise.allSettled([
    this.checkDatabase(),
    this.checkRedis(),  
    this.checkRabbitMQ(),
    this.checkExternalAPI(),
    this.checkFileSystem()
  ]);
  
  const failures = checks.filter(c => c.status === 'rejected');
  
  return {
    status: failures.length === 0 ? 'healthy' : 'degraded',
    timestamp: new Date().toISOString(),
    checks: checks.map((check, index) => ({
      name: ['database', 'redis', 'rabbitmq', 'external-api', 'filesystem'][index],
      status: check.status,
      details: check.status === 'fulfilled' ? check.value : check.reason
    }))
  };
}
```

### 3. Custom Health Check Scripts

```dockerfile
# Trong Dockerfile
COPY health-check.sh /usr/local/bin/
RUN chmod +x /usr/local/bin/health-check.sh

HEALTHCHECK --interval=30s --timeout=10s --retries=3 \
  CMD /usr/local/bin/health-check.sh
```

```bash
#!/bin/bash
# health-check.sh

# Check if main process running
if ! pgrep -f "node.*main.js" > /dev/null; then
  echo "Main process not running"
  exit 1
fi

# Check HTTP endpoint
if ! curl -f -s http://localhost:3000/health > /dev/null; then
  echo "HTTP health check failed"  
  exit 1
fi

# Check database connectivity
if ! node -e "
  const pg = require('pg');
  const client = new pg.Client(process.env.DATABASE_URL);
  client.connect().then(() => {
    client.query('SELECT 1').then(() => {
      client.end();
      process.exit(0);
    });
  }).catch(() => process.exit(1));
"; then
  echo "Database health check failed"
  exit 1
fi

echo "All health checks passed"
exit 0
```

---

## 📊 Monitoring Health Check Status

### Docker Commands

```bash
# Xem health status của tất cả containers
$ docker ps
CONTAINER ID   STATUS
abc123        Up 5 minutes (healthy)
def456        Up 3 minutes (health: starting)  
ghi789        Up 1 minute (unhealthy)

# Chi tiết health check của 1 container
$ docker inspect booking-service | grep -A 20 Health

# Xem health check logs
$ docker inspect --format='{{json .State.Health}}' booking-service | jq
```

### Docker Compose

```bash
# Status overview
$ docker-compose ps
NAME              STATUS
postgres          Up 5 minutes (healthy)
rabbitmq          Up 5 minutes (healthy)  
booking-service   Up 2 minutes (health: starting)

# Watch health status real-time
$ watch 'docker-compose ps'
```

---

## 🎯 Best Practices

### 1. Health Check Design

✅ **DO:**
- Check actual functionality, not just process existence
- Include dependencies in app health checks
- Use appropriate timeouts for each service type
- Test health checks in development

❌ **DON'T:**
- Make health checks too expensive (complex queries)
- Check external services beyond your control  
- Use health checks for monitoring metrics
- Ignore health check failures in logs

### 2. Performance Considerations

```yaml
# Lightweight health checks
postgres:
  healthcheck:
    test: ["CMD-SHELL", "pg_isready"]  # Fast, lightweight
    # NOT: ["CMD-SHELL", "psql -c 'SELECT COUNT(*) FROM users'"]  # Slow, expensive
```

### 3. Environment-specific Configurations

```yaml
# Development: More frequent, shorter timeouts
postgres:
  healthcheck:
    interval: 5s
    timeout: 3s
    retries: 3

# Production: Less frequent, more tolerant  
postgres:
  healthcheck:
    interval: 30s
    timeout: 10s
    retries: 5
    start_period: 60s  # Grace period for slow starts
```

---

## 🎉 Kết luận

### Health Check là "Bảo hiểm" cho ứng dụng:

1. **🛡️ Prevents cascading failures**
   - Services chỉ start khi dependencies sẵn sàng
   - Tránh domino effect khi 1 service fail

2. **🔄 Enables self-healing**
   - Auto-restart unhealthy containers
   - Load balancers remove unhealthy instances

3. **📊 Provides visibility**  
   - Clear status: starting → healthy → unhealthy
   - Easy monitoring và alerting

4. **🚀 Production reliability**
   - Graceful deployments
   - Zero-downtime updates
   - Automatic recovery

**Không có Health Check = Lái xe không có đèn báo nhiên liệu! 🚗⛽**

Bạn biết xe đang chạy, nhưng không biết khi nào hết xăng và chết máy giữa đường! 😅