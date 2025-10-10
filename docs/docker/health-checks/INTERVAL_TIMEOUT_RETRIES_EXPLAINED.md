# ⏰ Hiểu Rõ Interval, Timeout và Retries

## 🎯 Tổng quan đơn giản

Health Check giống như **"bác sĩ kiểm tra sức khỏe định kỳ"**:
- **Interval**: Bao lâu kiểm tra 1 lần
- **Timeout**: Chờ kết quả bao lâu  
- **Retries**: Cho phép "ốm" bao nhiều lần trước khi báo "bệnh nặng"

```yaml
healthcheck:
  interval: 10s    # Kiểm tra mỗi 10 giây
  timeout: 5s      # Chờ kết quả tối đa 5 giây
  retries: 3       # Cho phép thất bại 3 lần liên tiếp
```

---

## ⏱️ INTERVAL - Tần suất kiểm tra

### Ví dụ thực tế: Đo nhiệt độ

**Interval = 10s** nghĩa là:
```
T=0s:   Đo nhiệt độ lần 1
T=10s:  Đo nhiệt độ lần 2  
T=20s:  Đo nhiệt độ lần 3
T=30s:  Đo nhiệt độ lần 4
...
```

### Ví dụ với Docker:

```yaml
postgres:
  healthcheck:
    test: ["CMD-SHELL", "pg_isready -U postgres"]
    interval: 15s    # Kiểm tra mỗi 15 giây
```

**Timeline thực tế:**
```
09:00:00 - Health check #1: ✅ Healthy
09:00:15 - Health check #2: ✅ Healthy  
09:00:30 - Health check #3: ❌ Failed (DB bị lag)
09:00:45 - Health check #4: ✅ Healthy
09:01:00 - Health check #5: ✅ Healthy
```

### Chọn Interval phù hợp:

| Service Type | Recommended Interval | Lý do |
|--------------|---------------------|-------|
| Database | 10-30s | Stable, không cần check thường xuyên |
| Web API | 30s | Tránh overhead, vẫn detect issues nhanh |
| Critical Services | 5-10s | Cần detect problems sớm |
| Heavy Services | 60s | Tránh impact performance |

**❌ Interval quá ngắn (1s):**
```
T=0s: Check ✅
T=1s: Check ✅  
T=2s: Check ✅
T=3s: Check ✅
# Too much overhead! CPU/Memory waste
```

**❌ Interval quá dài (300s):**
```
T=0s:   Check ✅
T=300s: Check ❌  # Problem đã kéo dài 5 phút mới phát hiện!
```

---

## ⏳ TIMEOUT - Thời gian chờ kết quả

### Ví dụ thực tế: Gọi điện thoại

**Timeout = 5s** nghĩa là:
- Bấm số điện thoại
- Chờ tối đa 5 giây
- Nếu > 5s chưa có người nhấc máy → "Không liên lạc được"

### Ví dụ với Health Check:

```yaml
healthcheck:
  test: ["CMD", "curl", "http://localhost:3000/health"]
  timeout: 3s      # Curl phải hoàn thành trong 3 giây
```

**Các tình huống:**

#### ✅ Success Case:
```bash
T=0.0s: curl http://localhost:3000/health
T=0.5s: Received response 200 OK
        Result: HEALTHY ✅
```

#### ❌ Timeout Case:
```bash
T=0.0s: curl http://localhost:3000/health  
T=1.0s: Still waiting...
T=2.0s: Still waiting...
T=3.0s: TIMEOUT! Kill curl command
        Result: UNHEALTHY ❌
```

### Timeout cho từng loại service:

| Check Type | Recommended Timeout | Lý do |
|------------|-------------------|-------|
| `pg_isready` | 5s | Database queries có thể chậm |
| HTTP API calls | 3-10s | Network latency + processing |
| `curl localhost` | 2-5s | Local calls nhanh hơn |
| File system checks | 1-2s | Disk I/O usually fast |

### Ví dụ phức tạp hơn:

```typescript
// Health endpoint mất 8 giây để response
@Get('health')  
async getHealth() {
  // Check database - 3s
  await this.checkDatabase();
  
  // Check external API - 4s  
  await this.checkExternalService();
  
  // Process data - 1s
  return { status: 'ok' };  // Total: 8s
}
```

```yaml
# Timeout quá ngắn
healthcheck:
  test: ["CMD", "curl", "http://localhost:3000/health"]
  timeout: 5s    # ❌ Health endpoint cần 8s, sẽ luôn timeout!

# Timeout phù hợp  
healthcheck:
  test: ["CMD", "curl", "http://localhost:3000/health"]
  timeout: 15s   # ✅ Đủ thời gian cho endpoint hoàn thành
```

---

## 🔄 RETRIES - Số lần thử lại

### Ví dụ thực tế: Gọi cửa nhà bạn

**Retries = 3** nghĩa là:
- Gõ cửa lần 1: Không có người mở → Thử lại
- Gõ cửa lần 2: Không có người mở → Thử lại  
- Gõ cửa lần 3: Không có người mở → "Không có ai ở nhà"

### Timeline với Retries:

```yaml
healthcheck:
  test: ["CMD-SHELL", "pg_isready"]
  interval: 10s
  retries: 3     # Cho phép fail 3 lần liên tiếp
```

**Scenario 1: Temporary failure**
```
T=0s:  Health check ❌ (1/3 failures) - DB đang restart
T=10s: Health check ❌ (2/3 failures) - DB vẫn đang restart
T=20s: Health check ✅ (0/3 failures) - DB đã OK, reset counter
T=30s: Health check ✅ (0/3 failures)
```

**Scenario 2: Persistent failure**
```
T=0s:  Health check ❌ (1/3 failures) 
T=10s: Health check ❌ (2/3 failures)
T=20s: Health check ❌ (3/3 failures) → Container marked UNHEALTHY!
T=30s: Health check ❌ (still unhealthy)
```

### Tại sao cần Retries?

#### ❌ Không có Retries (retries: 0):
```yaml
retries: 0   # Ngay khi fail 1 lần → UNHEALTHY
```

**Problem:**
- Network blip 1 giây → Container restart
- Database lag tạm thời → Toàn bộ app down
- False positive quá nhiều

#### ✅ Có Retries hợp lý:
```yaml
retries: 3   # Cho phép fail 3 lần liên tiếp
```

**Benefit:**
- Tolerance cho temporary issues
- Phân biệt được real problems vs temporary glitches
- Stability cao hơn

### Chọn Retries phù hợp:

| Service Stability | Recommended Retries | Lý do |
|------------------|-------------------|-------|
| Very stable (Database) | 3-5 | Rarely fails, nhưng khi fail thì serious |
| Moderately stable (API) | 2-3 | Có thể có network issues |
| Unstable/External | 1-2 | Không muốn chờ quá lâu |
| Critical (never down) | 5-10 | Tránh false positives |

---

## 🧮 Tính toán thời gian thực tế

### Formula:
```
Thời gian tối đa để detect failure = 
    Interval × (Retries + 1) + (Timeout × Retries)
```

### Ví dụ 1: PostgreSQL
```yaml
healthcheck:
  interval: 10s
  timeout: 5s  
  retries: 3
```

**Calculation:**
- **Normal check**: Mỗi 10s check 1 lần
- **When failing**: 
  - Failure 1: 10s + 5s (timeout) = 15s
  - Failure 2: 10s + 5s (timeout) = 25s  
  - Failure 3: 10s + 5s (timeout) = 35s → UNHEALTHY
  
**Kết quả: Mất tối đa 35 giây để detect DB failure**

### Ví dụ 2: Fast API
```yaml
healthcheck:
  interval: 5s
  timeout: 2s
  retries: 2
```

**Calculation:**
- Failure 1: 5s + 2s = 7s
- Failure 2: 5s + 2s = 12s → UNHEALTHY

**Kết quả: Mất tối đa 12 giây để detect API failure**

---

## 🎯 Combination Examples (Kết hợp thực tế)

### 1. Development Environment (Nhanh, ít tolerant)
```yaml
postgres:
  healthcheck:
    test: ["CMD-SHELL", "pg_isready -U postgres"]
    interval: 5s     # Kiểm tra nhanh
    timeout: 3s      # Timeout ngắn
    retries: 2       # Ít tolerant
```

**Đặc điểm:**
- ✅ Detect problems nhanh (tối đa 13s)
- ✅ Good for development debugging
- ❌ Có thể false positive nếu máy chậm

### 2. Production Environment (Stable, more tolerant)
```yaml
postgres:
  healthcheck:
    test: ["CMD-SHELL", "pg_isready -U postgres"]  
    interval: 30s    # Kiểm tra ít hơn
    timeout: 10s     # Timeout dài hơn
    retries: 5       # Rất tolerant
    start_period: 60s # Grace period for startup
```

**Đặc điểm:**
- ✅ Very stable, ít false positives
- ✅ Tolerant với temporary load spikes
- ❌ Detect problems chậm hơn (tối đa 200s)

### 3. Critical Service (Balance)
```yaml
booking-service:
  healthcheck:
    test: ["CMD", "curl", "-f", "http://localhost:3000/api/v1/health"]
    interval: 15s    # Moderate frequency  
    timeout: 8s      # Enough for complex checks
    retries: 3       # Standard tolerance
```

**Đặc điểm:**
- ⚖️ Balance giữa speed và stability
- ✅ Reasonable detection time (~67s)
- ✅ Good for most production services

---

## 📊 Visual Timeline Example

**Configuration:**
```yaml
interval: 10s, timeout: 3s, retries: 2
```

**Scenario: Database có problem từ T=25s**

```
T=0s    Health Check ✅ (0/2) ━━━━━━━━━━━━━━━━━━━━━━ OK
T=10s   Health Check ✅ (0/2) ━━━━━━━━━━━━━━━━━━━━━━ OK  
T=20s   Health Check ✅ (0/2) ━━━━━━━━━━━━━━━━━━━━━━ OK
T=25s   [DATABASE PROBLEM STARTS] 💥
T=30s   Health Check ❌ (1/2) ━━━━━━━━━━━━━━━━━━━━━━ FAIL 1
T=40s   Health Check ❌ (2/2) ━━━━━━━━━━━━━━━━━━━━━━ FAIL 2 → UNHEALTHY!
T=50s   Health Check ❌       ━━━━━━━━━━━━━━━━━━━━━━ Still unhealthy
T=55s   [DATABASE FIXED] ✅
T=60s   Health Check ✅ (0/2) ━━━━━━━━━━━━━━━━━━━━━━ HEALTHY again!
```

**Analysis:**
- Problem started: T=25s
- Detected unhealthy: T=40s  
- **Detection delay: 15 seconds** ⏰
- Problem fixed: T=55s
- Detected healthy: T=60s
- **Recovery delay: 5 seconds** ⚡

---

## 🛠️ Best Practices & Common Mistakes

### ✅ Best Practices:

1. **Match timeout to check complexity:**
   ```yaml
   # Simple check
   test: ["CMD-SHELL", "pg_isready"]
   timeout: 3s
   
   # Complex check with multiple dependencies  
   test: ["CMD", "curl", "http://localhost:3000/deep-health"]
   timeout: 15s
   ```

2. **Environment-specific configs:**
   ```yaml
   # Development
   interval: 5s, timeout: 3s, retries: 1
   
   # Production
   interval: 30s, timeout: 10s, retries: 5
   ```

3. **Consider service startup time:**
   ```yaml
   # Slow-starting service
   healthcheck:
     interval: 10s
     timeout: 5s
     retries: 10        # Allow more retries during startup
     start_period: 120s # Don't count failures in first 2 minutes
   ```

### ❌ Common Mistakes:

1. **Timeout < Check duration:**
   ```yaml
   # ❌ BAD: Health endpoint takes 8s, timeout 5s
   timeout: 5s  # Will always fail!
   ```

2. **Too aggressive settings:**
   ```yaml
   # ❌ BAD: Too sensitive
   interval: 1s
   timeout: 1s  
   retries: 0   # Any tiny hiccup = restart
   ```

3. **Too lenient settings:**
   ```yaml  
   # ❌ BAD: Takes 10 minutes to detect real problems
   interval: 60s
   retries: 10
   ```

---

## 🎉 Tóm tắt với Analogy

### Health Check = Bác sĩ khám định kỳ 👨‍⚕️

- **Interval**: "Bao lâu đến khám 1 lần?" 
  - 10s = Rất lo lắng, khám liên tục
  - 30s = Bình thường, khám định kỳ
  - 300s = Quá chủ quan, hiếm khi khám

- **Timeout**: "Chờ bác sĩ khám bao lâu?"
  - 3s = Khám nhanh (đo huyết áp)  
  - 10s = Khám kỹ (xét nghiệm máu)
  - 30s = Khám rất chi tiết (MRI scan)

- **Retries**: "Bao nhiều lần 'không khỏe' liên tiếp thì báo 'bệnh'?"
  - 1 = Quá nhạy cảm, cảm lạnh nhẹ cũng panic
  - 3 = Hợp lý, chắc chắn có vấn đề mới báo  
  - 10 = Quá chủ quan, bệnh nặng mới nhận ra

**Kết luận: Cần balance để có "medical checkup" hiệu quả! ⚖️**