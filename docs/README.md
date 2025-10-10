# 📚 Docker & Health Checks - Complete Guide

## 🎯 Tổng quan

Đây là bộ tài liệu hoàn chỉnh về Docker setup và Health Checks cho Movie Theater Booking System. Tài liệu được tổ chức theo các chủ đề chính:

## 📋 Cấu trúc tài liệu

### 🐳 **Docker Foundation**
1. **[Docker Architecture Guide](./docker/DOCKER_ARCHITECTURE_GUIDE.md)** - Kiến trúc tổng thể và quyết định thiết kế
2. **[Docker Compose Explained](./docker/DOCKER_COMPOSE_EXPLAINED.md)** - Giải thích đơn giản docker-compose.yml
3. **[Without Docker Comparison](./docker/WITHOUT_DOCKER_COMPARISON.md)** - So sánh có/không Docker

### 🩺 **Health Checks Deep Dive**
4. **[Why Health Checks](./docker/health-checks/WHY_HEALTH_CHECKS.md)** - Tại sao cần health checks
5. **[Health Check Parameters](./docker/health-checks/INTERVAL_TIMEOUT_RETRIES_EXPLAINED.md)** - Interval, timeout, retries chi tiết
6. **[Unhealthy Causes](./docker/health-checks/UNHEALTHY_CAUSES_EXPLAINED.md)** - Nguyên nhân container unhealthy
7. **[Unhealthy Actions](./docker/health-checks/UNHEALTHY_ACTIONS_EXPLAINED.md)** - Chuyện gì xảy ra khi unhealthy
8. **[Debug Guide](./docker/health-checks/DEBUG_UNHEALTHY_GUIDE.md)** - Cách debug container unhealthy

---

## 🚀 Quick Start

Nếu bạn là người mới, đọc theo thứ tự:

### **Bước 1: Hiểu Docker cơ bản**
1. Đọc [Docker Compose Explained](./docker/DOCKER_COMPOSE_EXPLAINED.md) - Hiểu cơ bản
2. Đọc [Docker Architecture Guide](./docker/DOCKER_ARCHITECTURE_GUIDE.md) - Chi tiết kiến trúc
3. Đọc [Without Docker Comparison](./docker/WITHOUT_DOCKER_COMPARISON.md) - Hiểu tại sao cần Docker

### **Bước 2: Hiểu Health Checks**  
1. Đọc [Why Health Checks](./docker/health-checks/WHY_HEALTH_CHECKS.md) - Tại sao cần
2. Đọc [Health Check Parameters](./docker/health-checks/INTERVAL_TIMEOUT_RETRIES_EXPLAINED.md) - Cách config
3. Đọc [Unhealthy Causes](./docker/health-checks/UNHEALTHY_CAUSES_EXPLAINED.md) - Nguyên nhân lỗi

### **Bước 3: Troubleshooting**
1. Đọc [Unhealthy Actions](./docker/health-checks/UNHEALTHY_ACTIONS_EXPLAINED.md) - Hiểu workflow
2. Đọc [Debug Guide](./docker/health-checks/DEBUG_UNHEALTHY_GUIDE.md) - Cách debug thực tế

---

## 🎯 Use Cases

### **Tôi muốn setup Docker lần đầu:**
→ [Docker Compose Explained](./docker/DOCKER_COMPOSE_EXPLAINED.md)

### **Tôi muốn hiểu tại sao cần Docker:**
→ [Without Docker Comparison](./docker/WITHOUT_DOCKER_COMPARISON.md)

### **Container bị unhealthy, tôi cần debug:**
→ [Debug Guide](./docker/health-checks/DEBUG_UNHEALTHY_GUIDE.md)

### **Tôi muốn hiểu health check parameters:**
→ [Health Check Parameters](./docker/health-checks/INTERVAL_TIMEOUT_RETRIES_EXPLAINED.md)

### **Tôi muốn setup production:**
→ [Docker Architecture Guide](./docker/DOCKER_ARCHITECTURE_GUIDE.md)

---

## 🏗️ Project Context

Những tài liệu này được tạo trong quá trình setup Docker cho **Movie Theater Booking System** gồm:
- **PostgreSQL** (Database)
- **RabbitMQ** (Message Queue) 
- **NestJS** (Booking Service API)

**Current setup:**
```bash
cd infra-service
docker-compose up -d
```

**Services available:**
- PostgreSQL: `localhost:5433`
- RabbitMQ Management: `localhost:15672`
- Booking API: `localhost:3000`
- Swagger Docs: `localhost:3000/api/docs`

---

## 🤝 Contributing

Nếu bạn có thêm insights hoặc muốn bổ sung:
1. Tạo file .md trong thư mục phù hợp
2. Update README này với link mới
3. Follow naming convention: `TOPIC_SUBTOPIC_EXPLAINED.md`

---

## 📞 Support

Nếu gặp issues với Docker setup:
1. Đọc [Debug Guide](./docker/health-checks/DEBUG_UNHEALTHY_GUIDE.md) trước
2. Check [Unhealthy Causes](./docker/health-checks/UNHEALTHY_CAUSES_EXPLAINED.md) cho common problems
3. Use debugging script trong Debug Guide

**Happy Dockerizing! 🐳✨**