# 🐳 Docker Documentation

## 📋 Tổng quan

Tài liệu về Docker setup và architecture cho Movie Theater Booking System.

## 📚 Danh sách tài liệu

### 🏗️ **Architecture & Setup**
- **[DOCKER_ARCHITECTURE_GUIDE.md](./DOCKER_ARCHITECTURE_GUIDE.md)** - Kiến trúc tổng thể, quyết định thiết kế và production readiness
- **[DOCKER_COMPOSE_EXPLAINED.md](./DOCKER_COMPOSE_EXPLAINED.md)** - Giải thích đơn giản docker-compose.yml từng phần
- **[WITHOUT_DOCKER_COMPARISON.md](./WITHOUT_DOCKER_COMPARISON.md)** - So sánh có/không Docker, lý do nên dùng

### 🩺 **Health Checks**
- **[health-checks/](./health-checks/)** - Thư mục chuyên về Health Checks

## 🎯 Đọc theo thứ tự

### **Người mới bắt đầu:**
1. [DOCKER_COMPOSE_EXPLAINED.md](./DOCKER_COMPOSE_EXPLAINED.md) - Hiểu cơ bản nhất
2. [WITHOUT_DOCKER_COMPARISON.md](./WITHOUT_DOCKER_COMPARISON.md) - Hiểu tại sao cần Docker
3. [DOCKER_ARCHITECTURE_GUIDE.md](./DOCKER_ARCHITECTURE_GUIDE.md) - Deep dive architecture

### **Production setup:**
1. [DOCKER_ARCHITECTURE_GUIDE.md](./DOCKER_ARCHITECTURE_GUIDE.md) - Architecture decisions
2. [health-checks/](./health-checks/) - Monitoring & reliability

## 🚀 Quick Commands

```bash
# Start all services
docker-compose up -d

# Check status  
docker-compose ps

# View logs
docker-compose logs -f

# Stop all
docker-compose down
```

## 🔗 Related

- [Health Checks Documentation](./health-checks/) - Chi tiết về health monitoring
- [Project Documentation](../project/) - Business logic và requirements
- [Git Documentation](../git/) - Version control practices