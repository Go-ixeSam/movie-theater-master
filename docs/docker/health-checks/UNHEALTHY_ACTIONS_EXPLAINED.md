# 🚨 Chuyện Gì Xảy Ra Khi Container UNHEALTHY?

## 🤔 Docker phát hiện Unhealthy - Rồi sao?

### Câu trả lời ngắn gọn:
**Docker chỉ MARKING status, KHÔNG tự động restart!** 😱

```bash
$ docker ps
CONTAINER ID   STATUS
abc123        Up 5 minutes (unhealthy)  ← Chỉ báo status, container vẫn chạy!
```

**Docker health check ≠ Auto-healing system**

---

## 📋 Actions Docker thực hiện khi Unhealthy

### 1. ✅ Thay đổi Status
```bash
# Trước khi unhealthy
$ docker ps
CONTAINER ID   STATUS
abc123        Up 5 minutes (healthy)

# Sau khi unhealthy  
$ docker ps
CONTAINER ID   STATUS  
abc123        Up 5 minutes (unhealthy)  ← Chỉ thay đổi label
```

### 2. ✅ Ghi Logs
```bash
$ docker inspect postgres | grep -A 20 Health
"Health": {
  "Status": "unhealthy",
  "FailingStreak": 3,
  "Log": [
    {
      "Start": "2025-10-10T10:30:15Z",
      "End": "2025-10-10T10:30:20Z", 
      "ExitCode": 1,
      "Output": "pg_isready: rejecting connections"
    }
  ]
}
```

### 3. ✅ Trigger Events
```bash
# Docker events stream
$ docker events --filter container=postgres
2025-10-10T10:30:20Z container health_status: unhealthy (name=postgres)
```

### 4. ❌ KHÔNG tự động restart
```bash
# Container vẫn chạy, chỉ báo unhealthy
$ docker ps
CONTAINER ID   STATUS
abc123        Up 10 minutes (unhealthy)  ← Vẫn "Up", không restart!
```

---

## 🔧 Restart Policies - Cách Docker xử lý container failures

### Docker Restart Policies:

```yaml
services:
  postgres:
    restart: no              # Không restart (default)
    # restart: always         # Luôn restart khi stop
    # restart: on-failure     # Chỉ restart khi exit code != 0  
    # restart: unless-stopped # Restart trừ khi manual stop
```

### ⚠️ Health Check ≠ Restart Policy

```yaml
postgres:
  restart: always               # Restart khi container CRASH
  healthcheck:                 # Chỉ check và báo status
    test: ["CMD", "pg_isready"]
    retries: 3
```

**Kết quả:**
- Container **CRASH** (exit) → `restart: always` → Auto restart ✅
- Container **UNHEALTHY** (running but sick) → Không restart ❌

---

## 🚀 Giải pháp Auto-healing

### 1. Docker Compose với Healthcheck Dependencies

```yaml
services:
  postgres:
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U postgres"]
      interval: 30s
      retries: 3
      
  booking-service:
    depends_on:
      postgres:
        condition: service_healthy  # Chờ postgres healthy
    restart: always
```

**Workflow:**
1. `postgres` becomes unhealthy
2. `booking-service` **không bị restart** (đã chạy rồi)
3. Nếu restart `docker-compose`, `booking-service` sẽ chờ `postgres` healthy

**⚠️ Limitation: Chỉ work khi startup, không handle runtime failures**

### 2. Docker Swarm Mode (Production)

```yaml
# docker-stack.yml
version: '3.8'
services:
  postgres:
    image: postgres:15-alpine
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U postgres"]
      interval: 30s
      retries: 3
    deploy:
      replicas: 1
      restart_policy:
        condition: any           # Restart on any failure
        delay: 5s
      update_config:
        failure_action: rollback # Rollback on health check failure
```

**Docker Swarm actions:**
1. Container becomes unhealthy
2. **Swarm automatically restarts** container
3. If restart fails, **rollback** to previous version
4. **Load balancer** removes unhealthy instances

### 3. Kubernetes (Advanced)

```yaml
# k8s-deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: postgres
spec:
  replicas: 1
  template:
    spec:
      containers:
      - name: postgres
        image: postgres:15-alpine
        livenessProbe:          # Health check for restart
          exec:
            command: ["pg_isready", "-U", "postgres"]
          initialDelaySeconds: 30
          periodSeconds: 10
          failureThreshold: 3
        readinessProbe:         # Health check for traffic routing  
          exec:
            command: ["pg_isready", "-U", "postgres"]
          initialDelaySeconds: 5
          periodSeconds: 5
```

**Kubernetes actions:**
- **livenessProbe** fails → **Restart container** ✅
- **readinessProbe** fails → **Remove from load balancer** ✅

---

## 🛠️ Custom Auto-healing Solutions

### 1. Docker Healthcheck + Watchtower

**Watchtower**: Tool tự động update và restart containers

```yaml
# docker-compose.yml
services:
  postgres:
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U postgres"]
      interval: 30s
      retries: 3
      
  watchtower:
    image: containrrr/watchtower
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock
    environment:
      - WATCHTOWER_MONITOR_ONLY=false
      - WATCHTOWER_INCLUDE_STOPPED=true
    command: --interval 30 --cleanup
```

### 2. Custom Monitoring Script

```bash
#!/bin/bash
# health-monitor.sh

while true; do
  # Check container health status
  HEALTH=$(docker inspect --format='{{.State.Health.Status}}' postgres)
  
  if [ "$HEALTH" = "unhealthy" ]; then
    echo "$(date): postgres is unhealthy, restarting..."
    
    # Restart container
    docker restart postgres
    
    # Wait for restart
    sleep 60
    
    # Send alert
    curl -X POST "https://hooks.slack.com/webhook" \
      -d '{"text":"PostgreSQL container restarted due to health check failure"}'
  fi
  
  # Check every 30 seconds
  sleep 30
done
```

**Chạy script:**
```bash
# Background monitoring
nohup ./health-monitor.sh &
```

### 3. Docker Compose với Custom Restart Logic

```yaml
# docker-compose.yml
services:
  postgres:
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U postgres"]
      interval: 30s
      retries: 3
      
  booking-service:
    depends_on:
      postgres:
        condition: service_healthy
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:3000/api/v1/health"]
      interval: 30s
      retries: 3
      
  # Health monitor service
  health-monitor:
    image: alpine:latest
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock
      - ./health-monitor.sh:/monitor.sh
    command: sh /monitor.sh
    depends_on:
      - postgres
      - booking-service
```

---

## 📊 Production Monitoring & Alerting

### 1. Prometheus + Grafana Monitoring

```yaml
# Add to docker-compose.yml
services:
  # Existing services...
  
  prometheus:
    image: prom/prometheus
    ports:
      - "9090:9090"
    volumes:
      - ./prometheus.yml:/etc/prometheus/prometheus.yml
      
  grafana:
    image: grafana/grafana
    ports:
      - "3001:3000"
    environment:
      - GF_SECURITY_ADMIN_PASSWORD=admin
      
  cadvisor:
    image: gcr.io/cadvisor/cadvisor
    ports:
      - "8080:8080"
    volumes:
      - /:/rootfs:ro
      - /var/run:/var/run:ro
      - /sys:/sys:ro
      - /var/lib/docker/:/var/lib/docker:ro
```

**prometheus.yml:**
```yaml
global:
  scrape_interval: 15s

scrape_configs:
  - job_name: 'docker'
    static_configs:
      - targets: ['cadvisor:8080']
        
rule_files:
  - "alert_rules.yml"
  
alerting:
  alertmanagers:
    - static_configs:
        - targets: ['alertmanager:9093']
```

**alert_rules.yml:**
```yaml
groups:
- name: docker_health
  rules:
  - alert: ContainerUnhealthy
    expr: container_health_status{health_status="unhealthy"} == 1
    for: 1m
    labels:
      severity: warning
    annotations:
      summary: "Container {{ $labels.name }} is unhealthy"
      description: "Container has been unhealthy for more than 1 minute"
      
  - alert: ContainerHighMemory
    expr: container_memory_usage_bytes / container_spec_memory_limit_bytes > 0.9
    for: 2m
    labels:
      severity: critical
    annotations:
      summary: "Container {{ $labels.name }} high memory usage"
```

### 2. Slack/Discord Notifications

```javascript
// health-notifier.js
const { WebClient } = require('@slack/web-api');
const Docker = require('dockerode');

const slack = new WebClient(process.env.SLACK_TOKEN);
const docker = new Docker();

async function checkContainerHealth() {
  const containers = await docker.listContainers();
  
  for (const container of containers) {
    const inspect = await docker.getContainer(container.Id).inspect();
    
    if (inspect.State.Health && inspect.State.Health.Status === 'unhealthy') {
      await slack.chat.postMessage({
        channel: '#alerts',
        text: `🚨 Container ${container.Names[0]} is unhealthy!`,
        attachments: [{
          color: 'danger',
          fields: [{
            title: 'Container ID',
            value: container.Id.slice(0, 12),
            short: true
          }, {
            title: 'Image',
            value: container.Image,
            short: true
          }, {
            title: 'Last Health Check',
            value: inspect.State.Health.Log[0]?.Output || 'No output',
            short: false
          }]
        }]
      });
      
      // Restart container
      console.log(`Restarting unhealthy container: ${container.Names[0]}`);
      await docker.getContainer(container.Id).restart();
    }
  }
}

// Check every minute
setInterval(checkContainerHealth, 60000);
```

---

## 🔄 Complete Auto-healing Workflow

### Scenario: PostgreSQL becomes unhealthy

```mermaid
graph TD
    A[PostgreSQL Running] --> B[Health Check Fails]
    B --> C[Retry 1: Fail]
    C --> D[Retry 2: Fail] 
    D --> E[Retry 3: Fail]
    E --> F[Status: UNHEALTHY]
    F --> G[Monitoring Detects]
    G --> H[Send Alert to Slack]
    H --> I[Auto-restart Container]
    I --> J[Wait for Health Check]
    J --> K{Health Check Passes?}
    K -->|Yes| L[Status: HEALTHY] 
    K -->|No| M[Escalate to On-call]
    L --> N[Send Recovery Notification]
```

### Production Implementation:

```yaml
# docker-compose.prod.yml
version: '3.8'
services:
  postgres:
    image: postgres:15-alpine
    restart: unless-stopped
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U postgres -d movie_theater_booking"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 60s
    deploy:
      resources:
        limits:
          memory: 1G
          cpus: '0.5'
    logging:
      driver: "fluentd"
      options:
        fluentd-address: "localhost:24224"
        tag: "postgres"
        
  booking-service:
    build: ../booking-service
    restart: unless-stopped
    depends_on:
      postgres:
        condition: service_healthy
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:3000/api/v1/health"]
      interval: 30s
      timeout: 15s
      retries: 3
    deploy:
      resources:
        limits:
          memory: 512M
          cpus: '0.3'
          
  # Auto-healing service
  autoheal:
    image: willfarrell/autoheal:latest
    environment:
      - AUTOHEAL_CONTAINER_LABEL=all
      - AUTOHEAL_INTERVAL=5
      - AUTOHEAL_START_PERIOD=0
      - AUTOHEAL_DEFAULT_STOP_TIMEOUT=10
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock
    restart: always
```

**Autoheal service:**
- **Monitor** tất cả containers với health checks
- **Auto-restart** unhealthy containers
- **Configurable** intervals và timeouts
- **Logging** tất cả restart actions

---

## 🎯 Best Practices Summary

### ✅ DO:

1. **Combine health checks với monitoring:**
   ```yaml
   # Health check + Auto-restart + Monitoring
   healthcheck: {...}
   restart: unless-stopped
   logging: {...}
   ```

2. **Implement graceful degradation:**
   ```typescript
   // Trong application
   @Get('health')
   async healthCheck() {
     const dbStatus = await this.checkDB().catch(() => 'degraded');
     return {
       status: dbStatus === 'healthy' ? 'healthy' : 'degraded',
       services: { database: dbStatus }
     };
   }
   ```

3. **Set up proper alerting:**
   - Slack/Discord notifications
   - Email alerts for critical failures
   - PagerDuty cho production incidents

4. **Use external orchestration cho production:**
   - Docker Swarm hoặc Kubernetes
   - Managed services (AWS ECS, GCP Cloud Run)

### ❌ DON'T:

1. **Rely chỉ trên Docker health checks:**
   - Health check chỉ là detection, không phải solution

2. **Restart containers quá nhanh:**
   - Có thể gây cascading failures
   - Cần backoff delays

3. **Ignore underlying problems:**
   - Auto-restart che giấu root causes
   - Cần investigate tại sao unhealthy

---

## 🎉 Kết luận

### Docker Health Check workflow:

1. **🩺 Detection**: Health check fails → Status = unhealthy
2. **📊 Monitoring**: External tools detect unhealthy status  
3. **🚨 Alerting**: Send notifications to team
4. **🔧 Action**: Auto-restart hoặc manual intervention
5. **✅ Recovery**: Verify service back to healthy
6. **📋 Analysis**: Investigate root cause

**Key takeaway: Health checks chỉ là "cảnh báo", bạn cần "hệ thống phản ứng" để xử lý!** 🚨➡️🔧