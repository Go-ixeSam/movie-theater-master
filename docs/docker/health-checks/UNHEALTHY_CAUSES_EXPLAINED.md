# 🩺 Nguyên nhân khiến Docker Container bị UNHEALTHY

## 🔍 Tổng quan

Container bị unhealthy khi **health check command fails** liên tiếp theo số lần được config trong `retries`.

```yaml
healthcheck:
  test: ["CMD-SHELL", "pg_isready -U postgres"]
  retries: 3  # Fail 3 lần liên tiếp → UNHEALTHY
```

**Nguyên tắc:** Health check command return **exit code ≠ 0** = FAIL

---

## 💾 1. DATABASE ISSUES (PostgreSQL/MySQL/MongoDB)

### 1.1 **Database Service Not Ready**
```bash
# Health check command
pg_isready -U postgres -d movie_theater_booking

# Possible failures:
pg_isready: rejecting connections          # DB starting up
pg_isready: server doesn't accept connections  # DB crashed
pg_isready: database "movie_theater_booking" does not exist  # Wrong DB name
```

**Nguyên nhân:**
- ❌ Database chưa finish startup process
- ❌ Database process crashed/killed
- ❌ Wrong database name trong health check
- ❌ Wrong username/password

### 1.2 **Resource Exhaustion**
```bash
# Database log errors:
FATAL: remaining connection slots are reserved for superuser
ERROR: out of memory for query result
ERROR: could not extend file: No space left on device
```

**Nguyên nhân:**
- 🔥 **Too many connections**: Connection pool exhausted
- 💾 **Out of memory**: Database using too much RAM
- 💿 **Disk full**: No space for database files
- ⚡ **CPU overload**: Database queries taking too long

### 1.3 **Configuration Problems**
```yaml
# Wrong health check config
healthcheck:
  test: ["CMD-SHELL", "pg_isready -U wrong_user -d wrong_db"]  # ❌
  # Should be: pg_isready -U postgres -d movie_theater_booking
```

---

## 🐰 2. MESSAGE QUEUE ISSUES (RabbitMQ/Redis)

### 2.1 **RabbitMQ Service Problems**
```bash
# Health check command
rabbitmq-diagnostics -q ping

# Possible failures:
Error: unable to perform an operation on node rabbit@hostname
rabbitmq-diagnostics: command not found    # Missing command
Error: timeout waiting for rabbitmq        # Service hang
```

**Nguyên nhân:**
- ❌ RabbitMQ service not fully started
- ❌ Erlang VM crashed
- ❌ Memory/disk alarm triggered
- ❌ Network partition trong cluster

### 2.2 **Resource Limits**
```bash
# RabbitMQ logs:
=ERROR REPORT==== Memory alarm set ====
=ERROR REPORT==== Disk free space alarm set ====
Connection refused: {error,{socket_error,emfile}}  # Too many files open
```

**Nguyên nhân:**
- 💾 **Memory alarm**: RabbitMQ hit memory limit
- 💿 **Disk alarm**: Low disk space  
- 📁 **File descriptor limit**: Too many open connections
- 🌐 **Network issues**: Cannot bind to port

---

## 🚀 3. APPLICATION ISSUES (NestJS/Node.js)

### 3.1 **HTTP Health Endpoint Problems**
```yaml
# Health check
healthcheck:
  test: ["CMD", "curl", "-f", "http://localhost:3000/api/v1/health"]
```

```bash
# Possible curl failures:
curl: (7) Failed to connect to localhost port 3000: Connection refused
curl: (28) Operation timed out after 10000 milliseconds
curl: (22) The requested URL returned error: 500
curl: (6) Could not resolve host: localhost
```

**Nguyên nhân:**
- ❌ **Application crashed**: Node.js process died
- ❌ **Port not listening**: App not bound to port 3000
- ❌ **Health endpoint error**: `/health` route throwing exception
- ❌ **DNS resolution**: Cannot resolve `localhost`

### 3.2 **Application Performance Issues**
```typescript
// Slow health endpoint
@Get('health')
async getHealth() {
  // This takes 15 seconds but timeout is 10s
  const dbCheck = await this.slowDatabaseQuery();  // 8s
  const redisCheck = await this.checkRedis();      // 5s
  const apiCheck = await this.checkExternalAPI();  // 2s
  
  return { status: 'ok' };  // Total: 15s > 10s timeout = FAIL
}
```

**Nguyên nhân:**
- ⏱️ **Timeout**: Health check takes longer than configured timeout
- 🐌 **Slow queries**: Database operations too slow
- 🌐 **Network latency**: External API calls slow
- 💾 **Memory pressure**: GC pauses causing delays

### 3.3 **Dependency Failures**
```typescript
@Get('health')
async getHealth() {
  try {
    // Check database connectivity
    await this.dataSource.query('SELECT 1');
  } catch (error) {
    throw new Error('Database connection failed');  // Health check FAIL
  }
  
  try {
    // Check RabbitMQ connection  
    await this.rabbitMQService.checkConnection();
  } catch (error) {
    throw new Error('RabbitMQ connection failed');  // Health check FAIL
  }
  
  return { status: 'ok' };
}
```

**Nguyên nhân:**
- 🔗 **Database connection lost**: Network issues, DB restart
- 📨 **RabbitMQ disconnected**: Message queue unavailable
- 🌐 **External service down**: Third-party API failures
- 🔐 **Authentication issues**: Invalid credentials

---

## 🖥️ 4. SYSTEM-LEVEL ISSUES

### 4.1 **Resource Constraints**
```yaml
# Container resource limits
services:
  postgres:
    deploy:
      resources:
        limits:
          memory: 512M    # Too low for PostgreSQL
          cpus: '0.1'     # Too low CPU
```

**Nguyên nhân:**
- 💾 **Out of Memory**: Container hit memory limit → OOM kill
- ⚡ **CPU throttling**: Not enough CPU → slow responses
- 💿 **Disk I/O**: Slow disk → database timeouts
- 🌐 **Network bandwidth**: Limited network causing delays

### 4.2 **Docker Host Issues**
```bash
# Host system problems:
df -h                    # Check disk space
free -m                  # Check memory  
top                      # Check CPU usage
docker system df         # Check Docker space usage
```

**Nguyên nhân:**
- 💿 **Host disk full**: Docker cannot write logs/data
- 💾 **Host memory exhausted**: System swapping
- ⚡ **Host CPU overload**: Too many containers
- 🌐 **Network issues**: Docker network problems

---

## ⚙️ 5. CONFIGURATION ERRORS

### 5.1 **Wrong Health Check Command**
```yaml
# ❌ Common mistakes:
healthcheck:
  test: ["CMD-SHELL", "pg_ready"]           # Wrong command name
  test: ["CMD-SHELL", "curl localhost"]     # Missing port
  test: ["CMD", "wget", "google.com"]       # Wrong URL
  test: ["CMD-SHELL", "ps aux | grep app"]  # Complex command might fail
```

### 5.2 **Wrong Health Check Parameters**
```yaml
# ❌ Too aggressive settings:
healthcheck:
  test: ["CMD-SHELL", "pg_isready"]
  interval: 1s      # Too frequent
  timeout: 1s       # Too short for DB check
  retries: 1        # Too sensitive

# ✅ Better settings:
healthcheck:
  test: ["CMD-SHELL", "pg_isready -U postgres -d movie_theater_booking"]
  interval: 30s     # Reasonable frequency
  timeout: 10s      # Enough time for DB
  retries: 3        # Allow temporary failures
```

### 5.3 **Environment Variables Issues**
```yaml
# Health check dependent on env vars
services:
  booking-service:
    environment:
      DB_HOST: postgres
      DB_PORT: 5432     # Must match internal port
    healthcheck:
      test: ["CMD", "curl", "http://localhost:${PORT}/health"]  # PORT not set
```

---

## 🔄 6. TIMING ISSUES

### 6.1 **Startup Dependencies**
```yaml
# ❌ App starts before DB ready
services:
  booking-service:
    depends_on:
      - postgres      # Only waits for container start, not DB ready
```

```typescript
// App tries to connect immediately
async function bootstrap() {
  const app = await NestFactory.create(AppModule);
  await app.listen(3000);  // This might fail if DB not ready
}
```

### 6.2 **Cold Start Issues**
```bash
# First request after idle period
T=0s:    Health check request
T=0-5s:  Application cold start (loading modules, connecting DB)
T=6s:    Response ready, but timeout was 5s → FAIL
```

---

## 🛠️ 7. DEBUGGING UNHEALTHY CONTAINERS

### 7.1 **Check Health Status**
```bash
# View health status
docker ps --format "table {{.Names}}\t{{.Status}}"

# Detailed health info
docker inspect postgres | grep -A 20 Health

# Health check logs
docker inspect --format='{{json .State.Health}}' postgres | jq
```

### 7.2 **Manual Health Check**
```bash
# Run health check manually
docker exec postgres pg_isready -U postgres -d movie_theater_booking

# Check application logs
docker logs postgres
docker logs booking-service

# Interactive debugging
docker exec -it postgres bash
docker exec -it booking-service sh
```

### 7.3 **Test Health Endpoints**
```bash
# Test HTTP health endpoint
curl -v http://localhost:3000/api/v1/health

# Check with timeout
timeout 5s curl http://localhost:3000/api/v1/health

# Check internal endpoint
docker exec booking-service curl -f http://localhost:3000/api/v1/health
```

---

## 🎯 8. PREVENTION STRATEGIES

### 8.1 **Robust Health Checks**
```typescript
// Comprehensive health endpoint
@Get('health')
async healthCheck() {
  const checks = await Promise.allSettled([
    this.checkDatabase(),
    this.checkRedis(), 
    this.checkRabbitMQ(),
    this.checkDiskSpace(),
    this.checkMemory()
  ]);
  
  const failures = checks.filter(c => c.status === 'rejected');
  
  if (failures.length > 0) {
    throw new HttpException({
      status: 'degraded',
      failures: failures.map(f => f.reason)
    }, HttpStatus.SERVICE_UNAVAILABLE);
  }
  
  return {
    status: 'healthy',
    timestamp: new Date().toISOString(),
    uptime: process.uptime(),
    checks: checks.map(c => c.status === 'fulfilled' ? c.value : null)
  };
}
```

### 8.2 **Proper Resource Allocation**
```yaml
services:
  postgres:
    deploy:
      resources:
        limits:
          memory: 2G      # Adequate memory
          cpus: '1.0'     # Adequate CPU
        reservations:
          memory: 1G      # Guaranteed minimum
          cpus: '0.5'
```

### 8.3 **Monitoring & Alerting**
```yaml
# Add monitoring
services:
  postgres:
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U postgres -d movie_theater_booking"]
      interval: 30s
      timeout: 10s
      retries: 3
    logging:
      driver: "json-file"
      options:
        max-size: "10m"
        max-file: "3"
        
  # Health monitoring service
  health-monitor:
    image: prom/node-exporter
    ports:
      - "9100:9100"
```

---

## 📊 Common Scenarios Summary

| Scenario | Symptom | Root Cause | Solution |
|----------|---------|------------|----------|
| DB Overload | `pg_isready` fails | Too many connections | Increase connection limits, add connection pooling |
| App Cold Start | HTTP timeout | Slow application startup | Increase timeout, add startup probe |
| Memory Pressure | Random failures | Container OOM | Increase memory limits |
| Network Issues | Connection refused | Docker network problems | Check network config, DNS resolution |
| Disk Full | DB can't write | No space left | Clean up logs, increase disk space |
| Wrong Config | Command not found | Typo in health check | Fix health check command |
| Dependencies Down | External API fails | Third-party service issues | Add circuit breakers, fallbacks |

---

## 🎉 Key Takeaways

1. **🔍 Health Check Failures ≠ Application Failures**
   - Container có thể vẫn work nhưng performance degraded

2. **⚡ Most Common Causes:**
   - Resource constraints (memory, CPU, disk)
   - Network connectivity issues  
   - Configuration errors
   - Dependency service failures

3. **🛠️ Best Debugging Approach:**
   - Check health check logs: `docker inspect`
   - Run health check manually: `docker exec`  
   - Review application logs: `docker logs`
   - Monitor resource usage: `docker stats`

4. **🚀 Prevention is Better than Cure:**
   - Proper resource allocation
   - Robust health check endpoints
   - Comprehensive monitoring
   - Graceful error handling

**Remember: Unhealthy containers are usually a symptom of underlying issues, not the problem itself! 🩺**