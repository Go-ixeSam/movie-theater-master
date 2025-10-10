# 🔍 Debug Guide: Khi Container Unhealthy

## 🚨 Scenario: Phát hiện Container Unhealthy

```bash
$ docker ps
CONTAINER ID   STATUS
abc123        Up 10 minutes (unhealthy)  ← OH NO! 😱
```

**Đừng panic! Follow step-by-step guide này:** 📋

---

## 🎯 STEP 1: Thu thập thông tin cơ bản

### 1.1 Xem tổng quan containers
```bash
# Kiểm tra tất cả containers
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

# Kiểm tra resource usage
docker stats --no-stream

# Xem docker events gần đây
docker events --since 10m --filter type=container
```

### 1.2 Identify unhealthy container
```bash
# List chỉ unhealthy containers
docker ps --filter health=unhealthy

# Chi tiết specific container
docker inspect booking-service --format='{{.Name}}: {{.State.Health.Status}}'
```

---

## 🔬 STEP 2: Phân tích Health Check Details

### 2.1 Xem Health Check Configuration
```bash
# Xem config health check
docker inspect booking-service | grep -A 15 -B 5 '"Healthcheck"'

# Output example:
"Healthcheck": {
  "Test": ["CMD", "curl", "-f", "http://localhost:3000/api/v1/health"],
  "Interval": 30000000000,
  "Timeout": 10000000000,
  "Retries": 3
}
```

### 2.2 Xem Health Check History
```bash
# Detailed health logs
docker inspect booking-service --format='{{json .State.Health}}' | jq

# Output example:
{
  "Status": "unhealthy",
  "FailingStreak": 3,
  "Log": [
    {
      "Start": "2025-10-10T10:30:15Z",
      "End": "2025-10-10T10:30:25Z",
      "ExitCode": 7,          ← Failed với exit code 7
      "Output": "curl: (7) Failed to connect to localhost port 3000: Connection refused"
    }
  ]
}
```

**🔑 Key Information:**
- **ExitCode**: Mã lỗi của health check command
- **Output**: Error message chi tiết
- **FailingStreak**: Số lần fail liên tiếp
- **Start/End**: Timing của từng health check

---

## 📋 STEP 3: Phân tích Exit Codes

### Common Exit Codes & Meaning:

| Exit Code | Meaning | Common Cause |
|-----------|---------|--------------|
| **0** | Success ✅ | Health check passed |
| **1** | General error | Command failed, wrong syntax |
| **6** | DNS resolution failed | Cannot resolve hostname |
| **7** | Connection refused | Port not listening, service down |
| **22** | HTTP error (4xx/5xx) | Application error, endpoint failed |
| **28** | Timeout | Command took longer than timeout |
| **125** | Docker error | Health check command not found |
| **126** | Command not executable | Permission issues |
| **127** | Command not found | Wrong command path |

### Detailed Analysis Examples:

#### **Exit Code 7: Connection Refused**
```bash
"Output": "curl: (7) Failed to connect to localhost port 3000: Connection refused"
```
**Possible Causes:**
- ❌ Application process crashed/died
- ❌ App not listening on port 3000
- ❌ App listening on different interface (127.0.0.1 vs 0.0.0.0)

#### **Exit Code 22: HTTP Error**
```bash
"Output": "curl: (22) The requested URL returned error: 500"
```
**Possible Causes:**
- ❌ Application error in health endpoint
- ❌ Database connection issues
- ❌ Dependencies not available

#### **Exit Code 28: Timeout**
```bash
"Output": "curl: (28) Operation timed out after 10000 milliseconds"
```
**Possible Causes:**
- ❌ Application overloaded/slow
- ❌ Database queries taking too long
- ❌ Timeout setting too aggressive

---

## 🕵️ STEP 4: Deep Dive Investigation

### 4.1 Check Container Logs
```bash
# Recent logs (last 50 lines)
docker logs --tail 50 booking-service

# Live logs stream
docker logs -f booking-service

# Logs with timestamps
docker logs -t booking-service

# Logs from specific time
docker logs --since 2025-10-10T10:00:00 booking-service
```

**🔍 Look for:**
- Error messages
- Database connection errors
- Port binding issues
- Memory/resource warnings
- Crash stack traces

### 4.2 Interactive Container Debugging
```bash
# Access container shell
docker exec -it booking-service sh

# Inside container - check processes
ps aux

# Check listening ports
netstat -tlnp
# Or if netstat not available:
ss -tlnp

# Check environment variables
printenv | grep -E "(DB_|PORT|NODE_)"

# Test health check manually
curl -v http://localhost:3000/api/v1/health
```

### 4.3 Check Container Resources
```bash
# Current resource usage
docker stats booking-service --no-stream

# Resource limits
docker inspect booking-service | grep -A 10 -B 5 '"Memory"\|"CpuShares"'

# Check if hitting limits
docker exec booking-service cat /proc/meminfo | head -5
docker exec booking-service cat /proc/loadavg
```

---

## 🔧 STEP 5: Service-Specific Debugging

### 5.1 PostgreSQL Debugging
```bash
# Check PostgreSQL health manually
docker exec postgres pg_isready -U postgres -d movie_theater_booking

# Possible outputs:
# ✅ /var/run/postgresql:5432 - accepting connections
# ❌ /var/run/postgresql:5432 - rejecting connections  
# ❌ pg_isready: could not connect to server

# Check PostgreSQL logs
docker logs postgres | tail -20

# Connect to database manually
docker exec -it postgres psql -U postgres -d movie_theater_booking

# Inside PostgreSQL:
\l                          # List databases
\dt                         # List tables  
SELECT version();           # Check version
SHOW max_connections;       # Check connection limit
SELECT count(*) FROM pg_stat_activity;  # Current connections
```

**Common PostgreSQL Issues:**
```sql
-- Check for connection issues
SELECT state, count(*) FROM pg_stat_activity GROUP BY state;

-- Check for long-running queries
SELECT pid, state, query_start, query 
FROM pg_stat_activity 
WHERE state != 'idle' 
ORDER BY query_start;

-- Check for locks
SELECT blocked_locks.pid AS blocked_pid,
       blocking_locks.pid AS blocking_pid,
       blocked_activity.query AS blocked_statement
FROM pg_catalog.pg_locks blocked_locks
JOIN pg_catalog.pg_locks blocking_locks 
  ON blocking_locks.locktype = blocked_locks.locktype;
```

### 5.2 RabbitMQ Debugging
```bash
# Check RabbitMQ health manually  
docker exec rabbitmq rabbitmq-diagnostics -q ping

# Possible outputs:
# ✅ Ping succeeded
# ❌ Error: unable to perform an operation on node

# RabbitMQ status
docker exec rabbitmq rabbitmqctl status

# Check management interface
curl -u guest:guest http://localhost:15672/api/overview

# RabbitMQ logs
docker logs rabbitmq | tail -20
```

### 5.3 NestJS Application Debugging
```bash
# Check if Node.js process running
docker exec booking-service ps aux | grep node

# Check application logs for errors
docker logs booking-service | grep -i error

# Test health endpoint step by step
docker exec booking-service curl -v http://127.0.0.1:3000/api/v1/health
docker exec booking-service curl -v http://localhost:3000/api/v1/health  
curl -v http://localhost:3000/api/v1/health  # From host

# Check package.json scripts
docker exec booking-service cat package.json | grep -A 5 scripts
```

---

## 🚀 STEP 6: Real-time Monitoring

### 6.1 Watch Health Status
```bash
# Watch health status real-time
watch 'docker ps --format "table {{.Names}}\t{{.Status}}"'

# Watch specific container health
watch 'docker inspect booking-service --format="{{.State.Health.Status}}: {{.State.Health.FailingStreak}}"'
```

### 6.2 Monitor Resources
```bash
# Real-time resource monitoring
docker stats

# Monitor specific metrics
watch 'docker stats --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}" --no-stream'
```

### 6.3 Monitor Logs Live
```bash
# Multiple containers logs
docker-compose logs -f

# Specific service logs
docker logs -f booking-service | grep -E "(ERROR|WARN|health)"
```

---

## 🛠️ STEP 7: Common Fix Strategies

### 7.1 Quick Fixes
```bash
# Restart unhealthy container
docker restart booking-service

# Restart all services  
docker-compose restart

# Full rebuild if code changed
docker-compose build booking-service
docker-compose up -d booking-service
```

### 7.2 Configuration Adjustments
```yaml
# Adjust health check settings
healthcheck:
  test: ["CMD", "curl", "-f", "http://localhost:3000/api/v1/health"]
  interval: 60s        # Less frequent checks
  timeout: 30s         # Longer timeout
  retries: 5           # More tolerant
  start_period: 120s   # Grace period for startup
```

### 7.3 Resource Adjustments
```yaml
# Increase resource limits
services:
  booking-service:
    deploy:
      resources:
        limits:
          memory: 1G     # Increase from 512M
          cpus: '0.5'    # Increase CPU
```

---

## 📊 STEP 8: Comprehensive Health Report

### Create debugging script:
```bash
#!/bin/bash
# health-debug.sh

CONTAINER_NAME=${1:-booking-service}

echo "=== DOCKER HEALTH DEBUG REPORT ==="
echo "Container: $CONTAINER_NAME"
echo "Timestamp: $(date)"
echo ""

echo "=== CONTAINER STATUS ==="
docker ps --filter name=$CONTAINER_NAME --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
echo ""

echo "=== HEALTH CHECK CONFIG ==="
docker inspect $CONTAINER_NAME | grep -A 10 -B 2 '"Healthcheck"'
echo ""

echo "=== HEALTH CHECK HISTORY ==="  
docker inspect $CONTAINER_NAME --format='{{json .State.Health}}' | jq
echo ""

echo "=== RECENT LOGS (last 20 lines) ==="
docker logs --tail 20 $CONTAINER_NAME
echo ""

echo "=== RESOURCE USAGE ==="
docker stats $CONTAINER_NAME --no-stream
echo ""

echo "=== PROCESSES INSIDE CONTAINER ==="
docker exec $CONTAINER_NAME ps aux 2>/dev/null || echo "Cannot access container processes"
echo ""

echo "=== LISTENING PORTS ==="
docker exec $CONTAINER_NAME netstat -tlnp 2>/dev/null || echo "Cannot check ports"
echo ""

echo "=== MANUAL HEALTH CHECK ==="
case $CONTAINER_NAME in
  *postgres*) 
    docker exec $CONTAINER_NAME pg_isready -U postgres -d movie_theater_booking 2>/dev/null || echo "PostgreSQL health check failed"
    ;;
  *rabbitmq*)
    docker exec $CONTAINER_NAME rabbitmq-diagnostics -q ping 2>/dev/null || echo "RabbitMQ health check failed"  
    ;;
  *booking*)
    docker exec $CONTAINER_NAME curl -f http://localhost:3000/api/v1/health 2>/dev/null || echo "HTTP health check failed"
    ;;
esac
echo ""

echo "=== RECOMMENDATIONS ==="
HEALTH_STATUS=$(docker inspect $CONTAINER_NAME --format='{{.State.Health.Status}}' 2>/dev/null)
if [ "$HEALTH_STATUS" = "unhealthy" ]; then
  echo "🔧 Container is unhealthy. Try:"
  echo "   1. Check logs above for error messages"
  echo "   2. Run: docker restart $CONTAINER_NAME" 
  echo "   3. If problem persists: docker-compose build $CONTAINER_NAME"
  echo "   4. Check resource limits and adjust if needed"
else
  echo "✅ Container appears healthy"
fi
```

**Usage:**
```bash
chmod +x health-debug.sh
./health-debug.sh booking-service
./health-debug.sh postgres  
./health-debug.sh rabbitmq
```

---

## 🎯 Quick Reference Cheatsheet

### **Emergency Commands:**
```bash
# Quick status check
docker ps --filter health=unhealthy

# Quick restart unhealthy containers  
docker restart $(docker ps --filter health=unhealthy -q)

# Quick logs check
docker logs --tail 10 $(docker ps --filter health=unhealthy -q)
```

### **Investigation Workflow:**
1. 🔍 **Identify**: `docker ps` → find unhealthy containers
2. 📋 **Analyze**: `docker inspect` → check health history  
3. 📱 **Logs**: `docker logs` → find error messages
4. 🔧 **Test**: Manual health check inside container
5. 💾 **Resources**: `docker stats` → check limits
6. 🚀 **Fix**: Restart, rebuild, or adjust config
7. ✅ **Verify**: Monitor recovery

### **Common Patterns:**
- **Connection refused** → App crashed or port issues
- **HTTP 500** → Application code errors  
- **Timeout** → Performance/resource issues
- **Command not found** → Health check config errors

**Remember: Debugging is detective work! Follow the clues systematically! 🕵️‍♂️**