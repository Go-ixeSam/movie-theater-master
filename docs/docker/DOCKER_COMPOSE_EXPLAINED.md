# 🐳 Docker Compose Giải Thích Đơn Giản

## 🤔 Docker Compose là gì?

Hình dung Docker Compose như một **"bản thiết kế"** để xây dựng một **"tòa nhà"** (ứng dụng) gồm nhiều **"căn hộ"** (containers).

```
Tòa nhà "Movie Theater Booking"
├── Tầng 1: Database (PostgreSQL)     - Lưu trữ dữ liệu
├── Tầng 2: Message Queue (RabbitMQ)  - Xử lý tin nhắn  
└── Tầng 3: Application (NestJS)      - API chính
```

---

## 📋 Cấu trúc file docker-compose.yml

### 1. Khai báo Services (Các "căn hộ")

```yaml
services:  # Danh sách các ứng dụng cần chạy
  postgres:      # Tên service 1
  rabbitmq:      # Tên service 2  
  booking-service: # Tên service 3
```

**Hiểu đơn giản:**
- `services:` = "Tôi muốn chạy những ứng dụng này"
- Mỗi service = 1 container = 1 ứng dụng riêng biệt

---

## 🗄️ Service 1: PostgreSQL (Database)

### Cấu hình cơ bản
```yaml
postgres:
  container_name: postgres        # Tên container (như tên căn hộ)
  image: postgres:15-alpine      # "Blueprint" để tạo container
```

**Giải thích:**
- `container_name`: Đặt tên cho container, giống như đặt biển tên căn hộ
- `image`: Giống như "bản vẽ thiết kế" của PostgreSQL version 15

### Environment (Môi trường)
```yaml
environment:
  POSTGRES_DB: movie_theater_booking    # Tên database sẽ tạo
  POSTGRES_USER: postgres               # Username để login
  POSTGRES_PASSWORD: postgres           # Password để login
  TZ: Asia/Ho_Chi_Minh                 # Múi giờ VN
```

**Tại sao cần config này:**
- Giống như **"cài đặt ban đầu"** khi mua máy tính mới
- PostgreSQL cần biết: tạo database tên gì, user/password là gì
- `TZ`: Đảm bảo time trong database đúng giờ VN

### Ports (Cổng kết nối)
```yaml
ports:
  - "5433:5432"    # Máy tính:Container
```

**Hiểu đơn giản:**
```
Máy tính của bạn     Docker Container
     5433        <->        5432
```

- Khi bạn connect `localhost:5433` → Docker chuyển đến `postgres:5432`
- Tại sao không dùng 5432? Tránh conflict nếu bạn đã cài PostgreSQL local

### Volumes (Lưu trữ dữ liệu)
```yaml
volumes:
  - postgres_data:/var/lib/postgresql/data    # Lưu data
  - ./init-scripts:/docker-entrypoint-initdb.d  # Scripts khởi tạo
```

**Tại sao cần volumes:**
```
Không có volume:      Có volume:
Container restart  →  Container restart
    ↓                     ↓  
Data bị mất! 😱       Data vẫn còn! 😊
```

---

## 🐰 Service 2: RabbitMQ (Message Queue)

### Cấu hình cơ bản
```yaml
rabbitmq:
  container_name: rabbitmq
  image: rabbitmq:3-management-alpine
```

**Tại sao chọn `management-alpine`:**
- `management`: Có giao diện web để xem messages
- `alpine`: Version nhỏ gọn, tiết kiệm dung lượng

### Ports
```yaml
ports:
  - "5672:5672"    # Port cho ứng dụng kết nối
  - "15672:15672"  # Port cho web interface
```

**2 ports khác nhau:**
- `5672`: Ứng dụng (NestJS) dùng port này để gửi/nhận messages
- `15672`: Bạn mở browser `localhost:15672` để xem giao diện quản lý

---

## 🚀 Service 3: Booking Service (NestJS App)

### Build Configuration
```yaml
booking-service:
  build:
    context: ../booking-service    # Thư mục chứa code
    dockerfile: Dockerfile        # File hướng dẫn build
```

**Khác biệt với 2 service trước:**
- PostgreSQL & RabbitMQ: Dùng `image` có sẵn
- Booking Service: Phải `build` từ source code của bạn

### Environment Variables
```yaml
environment:
  # Kết nối Database  
  DB_HOST: postgres              # Tên service PostgreSQL
  DB_PORT: 5432                 # Port internal (không phải 5433)
  DB_USERNAME: postgres
  DB_PASSWORD: postgres
  DB_DATABASE: movie_theater_booking
  
  # Kết nối RabbitMQ
  RABBITMQ_URL: amqp://rabbitmq:5672    # URL kết nối RabbitMQ
  
  # Cấu hình ứng dụng
  NODE_ENV: production
  PORT: 3000
```

**Điểm quan trọng:**
- `DB_HOST: postgres` - Dùng **tên service**, không phải IP
- `DB_PORT: 5432` - Port **internal**, không phải port host (5433)

### Dependencies (Thứ tự khởi động)
```yaml
depends_on:
  postgres:
    condition: service_healthy    # Chờ PostgreSQL sẵn sàng
  rabbitmq:  
    condition: service_healthy    # Chờ RabbitMQ sẵn sàng
```

**Tại sao cần depends_on:**
```
Không có depends_on:           Có depends_on:
┌─────────────────────┐       ┌─────────────────────┐
│ App starts first    │       │ PostgreSQL starts   │
│ ↓                   │       │ ↓                   │
│ Cannot connect DB!  │  VS   │ RabbitMQ starts     │
│ ❌ App crashes      │       │ ↓                   │
└─────────────────────┘       │ App starts safely   │
                              │ ✅ All connected    │
                              └─────────────────────┘
```

---

## 🌐 Networks (Mạng nội bộ)

```yaml
networks:
  movie-theater-network:
    driver: bridge
    name: booking-network
```

**Tại sao cần custom network:**

### Trước khi có network:
```
Container A: IP 172.17.0.2
Container B: IP 172.17.0.3
Container C: IP 172.17.0.4

❌ Phải nhớ IP → khó quản lý
❌ IP thay đổi khi restart
```

### Sau khi có network:
```yaml
# Trong booking-service, connect database:
DB_HOST: postgres     # ✅ Dùng tên, không cần IP

# Docker tự động resolve:
postgres → 172.17.0.2
```

**Network như "hệ thống điện thoại nội bộ":**
- Gọi "postgres" thay vì nhớ số máy lẻ
- Tự động tìm đúng địa chỉ

---

## 💾 Volumes (Lưu trữ dữ liệu)

```yaml
volumes:
  postgres_data:
    name: postgres-data
  rabbitmq_data:
    name: rabbitmq-data
```

**Tại sao cần define volumes:**

### Không define volumes:
```bash
docker-compose down    # Xóa containers
docker-compose up      # Tạo lại containers
# ❌ Data PostgreSQL bị mất!
```

### Có define volumes:
```bash
docker-compose down    # Xóa containers, GIỮ volumes
docker-compose up      # Tạo lại containers
# ✅ Data PostgreSQL vẫn còn!
```

---

## ⚕️ Health Checks (Kiểm tra sức khỏe)

### PostgreSQL Health Check
```yaml
healthcheck:
  test: ["CMD-SHELL", "pg_isready -U postgres -d movie_theater_booking"]
  interval: 10s      # Kiểm tra mỗi 10 giây
  timeout: 5s        # Timeout sau 5 giây
  retries: 5         # Thử lại 5 lần
```

**Ý nghĩa:**
- `pg_isready`: Lệnh kiểm tra PostgreSQL có sẵn sàng không
- **interval: 10s**: Kiểm tra liên tục mỗi 10 giây
- **retries: 5**: Cho phép thất bại 5 lần trước khi báo "unhealthy"

### Tại sao cần health checks:

```
Không có health check:         Có health check:
┌─────────────────────┐       ┌─────────────────────┐
│ Container running   │       │ Container running   │
│ ≠                   │  VS   │ +                   │
│ Service ready       │       │ Service ready       │
│                     │       │ =                   │
│ ❌ App may fail     │       │ ✅ Truly healthy    │
└─────────────────────┘       └─────────────────────┘
```

---

## 🔄 Workflow: Chuyện gì xảy ra khi chạy `docker-compose up`

### Bước 1: Tạo Network
```bash
[+] Network booking-network Created
```
Tạo "đường dây nội bộ" cho các containers giao tiếp

### Bước 2: Tạo Volumes  
```bash
[+] Volume postgres-data Created
[+] Volume rabbitmq-data Created
```
Tạo "ổ cứng ảo" để lưu data

### Bước 3: Start PostgreSQL
```bash
[+] Container postgres Starting...
[+] Container postgres Healthy    # Sau khi health check pass
```

### Bước 4: Start RabbitMQ
```bash 
[+] Container rabbitmq Starting...
[+] Container rabbitmq Healthy    # Sau khi health check pass
```

### Bước 5: Start Booking Service
```bash
[+] Container booking-service Starting...
# Chỉ start sau khi postgres & rabbitmq healthy
```

### Bước 6: Tất cả sẵn sàng!
```
✅ postgres:       localhost:5433
✅ rabbitmq:       localhost:15672 (web UI)
✅ booking-service: localhost:3000
```

---

## 🎯 Tóm tắt đơn giản

### Docker Compose làm gì:
1. **Tạo 3 containers** độc lập nhưng kết nối với nhau
2. **Đảm bảo thứ tự khởi động** đúng (DB → Queue → App)  
3. **Lưu trữ data** không bị mất khi restart
4. **Kết nối mạng** để containers "nói chuyện" với nhau
5. **Monitor sức khỏe** của từng service

### Lợi ích:
- ✅ **1 lệnh setup everything**: `docker-compose up -d`
- ✅ **Consistent environment** cho cả team
- ✅ **Data persistence** không sợ mất dữ liệu
- ✅ **Easy debugging** với logs và health checks
- ✅ **Production ready** foundation

### Khi nào dùng:
- 🔥 **Development**: Setup nhanh cho team mới  
- 🔥 **Testing**: Environment giống production
- 🔥 **Staging**: Deploy thử trước khi lên production
- 🔥 **Production**: Scale và monitor dễ dàng

**Kết luận: Docker Compose = "Công thức nấu ăn" để tạo ra một hệ thống hoàn chỉnh từ nhiều thành phần riêng lẻ!** 👨‍🍳🍲