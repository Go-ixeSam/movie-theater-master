# 🩺 Health Checks Documentation

## 📋 Tổng quan

Tài liệu chuyên sâu về Docker Health Checks - từ cơ bản đến advanced debugging.

## 📚 Danh sách tài liệu

### 🎯 **Fundamentals**
- **[WHY_HEALTH_CHECKS.md](./WHY_HEALTH_CHECKS.md)** - Tại sao cần health checks, vấn đề gì được giải quyết
- **[INTERVAL_TIMEOUT_RETRIES_EXPLAINED.md](./INTERVAL_TIMEOUT_RETRIES_EXPLAINED.md)** - Chi tiết interval, timeout, retries với ví dụ thực tế

### 🚨 **Troubleshooting**  
- **[UNHEALTHY_CAUSES_EXPLAINED.md](./UNHEALTHY_CAUSES_EXPLAINED.md)** - Nguyên nhân khiến container unhealthy
- **[UNHEALTHY_ACTIONS_EXPLAINED.md](./UNHEALTHY_ACTIONS_EXPLAINED.md)** - Chuyện gì xảy ra khi unhealthy, auto-healing
- **[DEBUG_UNHEALTHY_GUIDE.md](./DEBUG_UNHEALTHY_GUIDE.md)** - Step-by-step debug guide khi gặp unhealthy

## 🎓 Learning Path

### **Bước 1: Hiểu cơ bản**
1. [WHY_HEALTH_CHECKS.md](./WHY_HEALTH_CHECKS.md) - Tại sao cần health checks
2. [INTERVAL_TIMEOUT_RETRIES_EXPLAINED.md](./INTERVAL_TIMEOUT_RETRIES_EXPLAINED.md) - Cách config parameters

### **Bước 2: Troubleshooting**  
3. [UNHEALTHY_CAUSES_EXPLAINED.md](./UNHEALTHY_CAUSES_EXPLAINED.md) - Nguyên nhân problems
4. [UNHEALTHY_ACTIONS_EXPLAINED.md](./UNHEALTHY_ACTIONS_EXPLAINED.md) - Workflow khi unhealthy

### **Bước 3: Debugging mastery**
5. [DEBUG_UNHEALTHY_GUIDE.md](./DEBUG_UNHEALTHY_GUIDE.md) - Complete debugging toolkit

## 🆘 Emergency Help

### **Container unhealthy ngay bây giờ?**
→ [DEBUG_UNHEALTHY_GUIDE.md](./DEBUG_UNHEALTHY_GUIDE.md) - Go straight here!

### **Muốn hiểu health check config?**  
→ [INTERVAL_TIMEOUT_RETRIES_EXPLAINED.md](./INTERVAL_TIMEOUT_RETRIES_EXPLAINED.md)

### **Container restart liên tục?**
→ [UNHEALTHY_CAUSES_EXPLAINED.md](./UNHEALTHY_CAUSES_EXPLAINED.md) - Check common causes

## 🛠️ Quick Debug Commands

```bash
# Check health status
docker ps --format "table {{.Names}}\t{{.Status}}"

# Health check details
docker inspect <container> --format='{{json .State.Health}}' | jq

# Manual health check
docker exec <container> <health-command>

# Recent logs
docker logs --tail 20 <container>
```

## 📊 Health Check Examples

### **PostgreSQL:**
```yaml
healthcheck:
  test: ["CMD-SHELL", "pg_isready -U postgres -d movie_theater_booking"]
  interval: 30s
  timeout: 10s  
  retries: 3
```

### **RabbitMQ:**
```yaml
healthcheck:
  test: rabbitmq-diagnostics -q ping
  interval: 30s
  timeout: 30s
  retries: 3
```

### **NestJS API:**
```yaml  
healthcheck:
  test: ["CMD", "curl", "-f", "http://localhost:3000/api/v1/health"]
  interval: 30s
  timeout: 10s
  retries: 3
```

## 🔗 Related

- [Docker Documentation](../) - General Docker setup và architecture
- [Project Documentation](../../project/) - Business context
- [Git Documentation](../../git/) - Development workflow