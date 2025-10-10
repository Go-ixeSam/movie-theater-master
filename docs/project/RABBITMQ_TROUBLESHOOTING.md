# 🐰 RabbitMQ Troubleshooting Guide & Best Practices

> **Comprehensive guide for common RabbitMQ issues in high-traffic microservices environments**

---

## 🚨 **Common RabbitMQ Issues & Solutions**

### **1. Queue Full / Queue Overflow**

**📝 Problem:**
- Consumer xử lý không kịp tốc độ publisher gửi message
- Message mới có thể bị drop hoặc RabbitMQ tạm ngưng nhận thêm

**💡 Solutions:**
```typescript
// Set queue max length and TTL
await channel.assertQueue('booking.events', {
  durable: true,
  arguments: {
    'x-max-length': 10000,              // Max queue size
    'x-message-ttl': 3600000,           // 1 hour TTL
    'x-overflow': 'reject-publish',      // Reject new messages when full
    'x-dead-letter-exchange': 'booking.dlx'  // Dead letter exchange
  }
});

// Implement back-pressure in publisher
class EventPublisher {
  async publishWithBackpressure(exchange: string, routingKey: string, message: any) {
    const queueInfo = await this.channel.checkQueue('booking.events');
    
    if (queueInfo.messageCount > 8000) {
      throw new Error('Queue nearly full, applying back-pressure');
    }
    
    return this.channel.publish(exchange, routingKey, Buffer.from(JSON.stringify(message)));
  }
}
```

**🎯 Prevention:**
- Monitor queue depth with alerts at 80% capacity
- Scale consumers horizontally when queue grows
- Implement circuit breaker pattern

---

### **2. Memory/Disk Alarm**

**📝 Problem:**
- RabbitMQ bật cảnh báo khi dùng quá nhiều RAM/disk
- Tạm ngưng nhận message mới khi alarm được kích hoạt

**💡 Solutions:**
```yaml
# docker-compose.yml - RabbitMQ resource limits
services:
  rabbitmq:
    image: rabbitmq:3-management
    environment:
      RABBITMQ_VM_MEMORY_HIGH_WATERMARK: 0.7  # 70% of available RAM
      RABBITMQ_DISK_FREE_LIMIT: 2GB           # Min 2GB free disk
    deploy:
      resources:
        limits:
          memory: 2G
        reservations:
          memory: 1G
```

```typescript
// Monitor memory usage
class RabbitMQHealthCheck {
  async checkMemoryUsage() {
    const overview = await this.managementApi.getOverview();
    const memoryUsed = overview.memory_used;
    const memoryLimit = overview.memory_limit;
    
    if (memoryUsed / memoryLimit > 0.8) {
      console.warn('RabbitMQ memory usage high:', memoryUsed / memoryLimit);
      // Alert monitoring system
    }
  }
}
```

**🎯 Prevention:**
- Set appropriate memory limits (50-70% of system RAM)
- Monitor disk space and set up log rotation
- Use lazy queues for large message backlogs

---

### **3. Too Many Connections/Channels**

**📝 Problem:**
- Mỗi service mở quá nhiều connection hoặc channel
- Vượt giới hạn: "Too many connections/channels" error

**💡 Solutions:**
```typescript
// Connection pooling and reuse
class RabbitMQConnectionManager {
  private static instance: RabbitMQConnectionManager;
  private connection: Connection;
  private channels: Map<string, Channel> = new Map();

  async getChannel(name: string): Promise<Channel> {
    if (!this.channels.has(name)) {
      const channel = await this.connection.createChannel();
      
      // Configure channel prefetch
      await channel.prefetch(10); // Process max 10 messages at once
      
      this.channels.set(name, channel);
    }
    
    return this.channels.get(name);
  }

  async closeUnusedChannels() {
    // Close channels that haven't been used for 5 minutes
    const fiveMinutesAgo = Date.now() - 5 * 60 * 1000;
    
    for (const [name, channel] of this.channels.entries()) {
      if (channel.lastUsed < fiveMinutesAgo) {
        await channel.close();
        this.channels.delete(name);
      }
    }
  }
}
```

**🎯 Prevention:**
- Use connection pooling and channel reuse
- Set connection limits in RabbitMQ config
- Implement proper connection lifecycle management

---

### **4. Unacknowledged Messages**

**📝 Problem:**
- Consumer nhận message nhưng không gửi ack
- Message bị giữ lại, queue phình to

**💡 Solutions:**
```typescript
// Proper message acknowledgment with timeout
class BookingEventConsumer {
  @EventPattern('booking.created')
  async handleBookingCreated(data: BookingCreatedEvent, context: RmqContext) {
    const channel = context.getChannelRef();
    const originalMsg = context.getMessage();
    
    try {
      // Process message with timeout
      await Promise.race([
        this.processBookingCreated(data),
        this.timeoutPromise(30000) // 30 second timeout
      ]);
      
      // Acknowledge successful processing
      channel.ack(originalMsg);
      
    } catch (error) {
      console.error('Processing failed:', error);
      
      // Check retry count
      const retryCount = originalMsg.properties.headers?.['x-retry-count'] || 0;
      
      if (retryCount < 3) {
        // Retry with delay
        await this.scheduleRetry(data, retryCount + 1);
        channel.ack(originalMsg);
      } else {
        // Send to dead letter queue
        channel.nack(originalMsg, false, false);
      }
    }
  }
  
  private timeoutPromise(ms: number): Promise<never> {
    return new Promise((_, reject) => {
      setTimeout(() => reject(new Error('Processing timeout')), ms);
    });
  }
}
```

**🎯 Prevention:**
- Always acknowledge messages (ack/nack)
- Set consumer timeout limits
- Monitor unacked message count

---

### **5. Consumer Lag / Slow Consumer**

**📝 Problem:**
- Consumer xử lý chậm, backlog lớn, tài nguyên quá tải

**💡 Solutions:**
```typescript
// Parallel processing with controlled concurrency
class OptimizedConsumer {
  private processingQueue = new PQueue({ concurrency: 5 });
  private metrics = {
    processed: 0,
    failed: 0,
    avgProcessingTime: 0
  };

  @EventPattern('booking.created')
  async handleBookingCreated(data: BookingCreatedEvent) {
    return this.processingQueue.add(async () => {
      const startTime = Date.now();
      
      try {
        await this.processBooking(data);
        this.metrics.processed++;
      } catch (error) {
        this.metrics.failed++;
        throw error;
      } finally {
        const processingTime = Date.now() - startTime;
        this.updateAverageProcessingTime(processingTime);
      }
    });
  }

  // Auto-scaling based on queue depth
  async autoScale() {
    const queueInfo = await this.channel.checkQueue('booking.events');
    const backlog = queueInfo.messageCount;
    
    if (backlog > 100 && this.processingQueue.concurrency < 20) {
      this.processingQueue.concurrency += 2;
      console.log(`Scaled up to ${this.processingQueue.concurrency} concurrent workers`);
    } else if (backlog < 10 && this.processingQueue.concurrency > 2) {
      this.processingQueue.concurrency -= 1;
      console.log(`Scaled down to ${this.processingQueue.concurrency} concurrent workers`);
    }
  }
}
```

**🎯 Prevention:**
- Use prefetch limits to control load
- Implement parallel processing with limits
- Monitor processing metrics and auto-scale

---

### **6. Network Partition / Cluster Split-Brain**

**📝 Problem:**
- Các node không đồng bộ, mất message, cluster chia cắt

**💡 Solutions:**
```yaml
# rabbitmq.conf - Cluster configuration
cluster_formation.peer_discovery_backend = rabbit_peer_discovery_k8s
cluster_partition_handling = pause_minority
cluster_keepalive_interval = 10000

# High availability queues
queue_master_locator = min-masters
```

```typescript
// Connection with cluster failover
const connectionOptions = {
  protocol: 'amqp',
  hostname: process.env.RABBITMQ_HOST,
  port: 5672,
  username: process.env.RABBITMQ_USER,
  password: process.env.RABBITMQ_PASS,
  vhost: '/',
  // Cluster nodes for failover
  hosts: [
    'rabbitmq-node-1:5672',
    'rabbitmq-node-2:5672', 
    'rabbitmq-node-3:5672'
  ],
  // Connection recovery
  heartbeat: 60,
  connectionTimeout: 30000,
  reconnectTimeInSeconds: 10
};
```

**🎯 Prevention:**
- Use clustered RabbitMQ setup
- Configure proper partition handling
- Monitor cluster health continuously

---

### **7. Connection Timeout / Socket Timeout**

**📝 Problem:**
- Quá nhiều connection hoặc mạng chập chờn gây disconnect liên tục

**💡 Solutions:**
```typescript
// Robust connection handling with exponential backoff
class ResilientConnection {
  private reconnectDelay = 1000; // Start with 1 second
  private maxReconnectDelay = 30000; // Max 30 seconds
  private reconnectAttempts = 0;
  private maxReconnectAttempts = 10;

  async connect(): Promise<Connection> {
    try {
      const connection = await amqp.connect(this.connectionUrl, {
        heartbeat: 30, // 30 second heartbeat
        connectionTimeout: 10000, // 10 second connection timeout
      });

      // Reset reconnect parameters on successful connection
      this.reconnectDelay = 1000;
      this.reconnectAttempts = 0;

      // Handle connection errors
      connection.on('error', this.handleConnectionError.bind(this));
      connection.on('close', this.handleConnectionClose.bind(this));

      return connection;
    } catch (error) {
      await this.handleReconnect(error);
    }
  }

  private async handleReconnect(error: Error) {
    if (this.reconnectAttempts >= this.maxReconnectAttempts) {
      throw new Error('Max reconnection attempts exceeded');
    }

    console.log(`Reconnecting in ${this.reconnectDelay}ms (attempt ${this.reconnectAttempts + 1})`);
    
    await new Promise(resolve => setTimeout(resolve, this.reconnectDelay));
    
    // Exponential backoff
    this.reconnectDelay = Math.min(this.reconnectDelay * 2, this.maxReconnectDelay);
    this.reconnectAttempts++;
    
    return this.connect();
  }
}
```

**🎯 Prevention:**
- Implement exponential backoff for reconnections
- Set appropriate heartbeat intervals
- Monitor connection stability

---

### **8. Message Loss**

**📝 Problem:**
- Message bị mất nếu không cấu hình persistent/durable

**💡 Solutions:**
```typescript
// Ensure message durability
async function setupDurableQueue() {
  // Durable exchange - survives broker restart
  await channel.assertExchange('booking.events', 'topic', { 
    durable: true 
  });

  // Durable queue - survives broker restart  
  await channel.assertQueue('booking.confirmation', { 
    durable: true,
    arguments: {
      'x-queue-type': 'quorum' // Use quorum queues for better reliability
    }
  });

  // Persistent messages - written to disk
  const message = {
    bookingId: '12345',
    userId: 'user-456',
    timestamp: new Date().toISOString()
  };

  await channel.publish(
    'booking.events',
    'booking.created',
    Buffer.from(JSON.stringify(message)),
    { 
      persistent: true,  // Message survives broker restart
      mandatory: true,   // Return error if no route found
      deliveryMode: 2    // Persistent delivery mode
    }
  );
}

// Publisher confirms for guaranteed delivery
await channel.confirmSelect();

try {
  await channel.publish(exchange, routingKey, message, { persistent: true });
  console.log('Message published and confirmed');
} catch (error) {
  console.error('Message publication failed:', error);
  // Implement retry logic or store for later retry
}
```

**🎯 Prevention:**
- Use durable exchanges and queues
- Set messages as persistent
- Enable publisher confirms
- Use quorum queues for critical data

---

### **9. Message Duplication**

**📝 Problem:**
- Message bị đúp do retry, network partition, consumer không idempotent

**💡 Solutions:**
```typescript
// Idempotent message processing
class IdempotentBookingProcessor {
  private processedMessages = new Set<string>();
  private redis = new Redis(); // For distributed deduplication

  async processBookingEvent(event: BookingCreatedEvent, messageId: string) {
    // Check if already processed (local cache)
    if (this.processedMessages.has(messageId)) {
      console.log('Duplicate message detected (local):', messageId);
      return;
    }

    // Check distributed cache (Redis)
    const exists = await this.redis.exists(`processed:${messageId}`);
    if (exists) {
      console.log('Duplicate message detected (distributed):', messageId);
      return;
    }

    try {
      // Process the message
      await this.createBooking(event);

      // Mark as processed (with TTL to prevent memory leak)
      this.processedMessages.add(messageId);
      await this.redis.setex(`processed:${messageId}`, 3600, '1'); // 1 hour TTL

      // Clean local cache periodically
      if (this.processedMessages.size > 10000) {
        this.processedMessages.clear();
      }

    } catch (error) {
      // Don't mark as processed if it failed
      console.error('Processing failed, will retry:', error);
      throw error;
    }
  }

  // Generate deterministic message ID
  generateMessageId(event: BookingCreatedEvent): string {
    return `booking:${event.bookingId}:${event.version}:${event.timestamp}`;
  }
}
```

**🎯 Prevention:**
- Implement idempotent consumers
- Use unique message IDs for deduplication
- Store processing state in distributed cache

---

### **10. Resource Exhaustion (CPU, IO)**

**📝 Problem:**
- Quá nhiều message/consumer/publisher làm cạn kiệt CPU hoặc IO

**💡 Solutions:**
```typescript
// Resource-aware processing with throttling
class ResourceAwareProcessor {
  private cpuThreshold = 80; // 80% CPU usage threshold
  private memoryThreshold = 85; // 85% memory usage threshold
  private isThrottled = false;

  async processWithResourceMonitoring(processor: () => Promise<void>) {
    // Check system resources
    const systemLoad = await this.getSystemLoad();
    
    if (systemLoad.cpu > this.cpuThreshold || systemLoad.memory > this.memoryThreshold) {
      if (!this.isThrottled) {
        console.log('High resource usage detected, throttling processing');
        this.isThrottled = true;
      }
      
      // Delay processing when resources are high
      await new Promise(resolve => setTimeout(resolve, 1000));
    } else if (this.isThrottled) {
      console.log('Resource usage normalized, resuming normal processing');
      this.isThrottled = false;
    }

    await processor();
  }

  private async getSystemLoad() {
    const os = require('os');
    const process = require('process');
    
    return {
      cpu: os.loadavg()[0] / os.cpus().length * 100,
      memory: process.memoryUsage().rss / os.totalmem() * 100
    };
  }
}

// Circuit breaker for external services
class CircuitBreaker {
  private failureCount = 0;
  private failureThreshold = 5;
  private recoveryTimeout = 60000; // 1 minute
  private state: 'CLOSED' | 'OPEN' | 'HALF_OPEN' = 'CLOSED';
  private nextAttempt = Date.now();

  async execute<T>(operation: () => Promise<T>): Promise<T> {
    if (this.state === 'OPEN') {
      if (Date.now() < this.nextAttempt) {
        throw new Error('Circuit breaker is OPEN');
      }
      this.state = 'HALF_OPEN';
    }

    try {
      const result = await operation();
      this.onSuccess();
      return result;
    } catch (error) {
      this.onFailure();
      throw error;
    }
  }

  private onSuccess() {
    this.failureCount = 0;
    this.state = 'CLOSED';
  }

  private onFailure() {
    this.failureCount++;
    if (this.failureCount >= this.failureThreshold) {
      this.state = 'OPEN';
      this.nextAttempt = Date.now() + this.recoveryTimeout;
    }
  }
}
```

**🎯 Prevention:**
- Monitor system resources continuously
- Implement throttling and circuit breakers
- Use resource limits in containerized environments

---

## 🎯 **Movie Theater Project Specific Configurations**

### **Booking Service RabbitMQ Setup**

```typescript
// config/rabbitmq.config.ts
export const rabbitmqConfig = {
  transport: Transport.RMQ,
  options: {
    urls: [process.env.RABBITMQ_URL || 'amqp://localhost:5672'],
    queue: 'booking_queue',
    queueOptions: {
      durable: true,
      arguments: {
        'x-message-ttl': 600000,        // 10 minutes TTL
        'x-max-length': 5000,           // Max 5000 messages
        'x-overflow': 'reject-publish', // Reject when full
        'x-dead-letter-exchange': 'booking_dlx',
        'x-dead-letter-routing-key': 'booking_failed'
      },
    },
    prefetchCount: 10, // Process max 10 messages at once
    persistent: true,  // Message persistence
    noAck: false,     // Manual acknowledgment
  },
};
```

### **Production Monitoring Setup**

```typescript
// monitoring/rabbitmq-metrics.service.ts
@Injectable()
export class RabbitMQMetricsService {
  private readonly metrics = {
    messagesPublished: new Counter({ name: 'rabbitmq_messages_published_total' }),
    messagesConsumed: new Counter({ name: 'rabbitmq_messages_consumed_total' }),
    processingTime: new Histogram({ name: 'rabbitmq_message_processing_duration_seconds' }),
    queueDepth: new Gauge({ name: 'rabbitmq_queue_depth' })
  };

  @Cron('*/30 * * * * *') // Every 30 seconds
  async collectMetrics() {
    try {
      const queueInfo = await this.channel.checkQueue('booking_queue');
      this.metrics.queueDepth.set(queueInfo.messageCount);
      
      // Alert if queue depth is high
      if (queueInfo.messageCount > 1000) {
        await this.alertingService.sendAlert({
          level: 'WARNING',
          message: `High queue depth: ${queueInfo.messageCount} messages`
        });
      }
    } catch (error) {
      console.error('Failed to collect RabbitMQ metrics:', error);
    }
  }
}
```

### **Health Check Implementation**

```typescript
// health/rabbitmq.health.ts
@Injectable()
export class RabbitMQHealthIndicator extends HealthIndicator {
  async isHealthy(key: string): Promise<HealthIndicatorResult> {
    try {
      // Check connection
      await this.channel.checkQueue('booking_queue');
      
      // Check memory alarm
      const overview = await this.managementApi.getOverview();
      const memoryAlarm = overview.memory_alarm;
      const diskAlarm = overview.disk_free_alarm;
      
      if (memoryAlarm || diskAlarm) {
        throw new Error('RabbitMQ resource alarm triggered');
      }
      
      return this.getStatus(key, true, {
        status: 'connected',
        memory_alarm: memoryAlarm,
        disk_alarm: diskAlarm
      });
    } catch (error) {
      return this.getStatus(key, false, {
        status: 'disconnected',
        error: error.message
      });
    }
  }
}
```

---

## 📚 **Best Practices Summary**

### **✅ Do's:**
1. **Always use durable queues and persistent messages** for critical data
2. **Implement proper error handling** with retry logic and DLQ
3. **Monitor queue depth and processing metrics** continuously  
4. **Use connection pooling and channel reuse** to optimize resources
5. **Implement idempotent consumers** to handle duplicates gracefully
6. **Set appropriate resource limits** (memory, connections, channels)
7. **Use publisher confirms** for guaranteed message delivery
8. **Implement circuit breakers** for external service calls
9. **Configure proper TTL and max-length** for queues
10. **Use quorum queues** for high-availability scenarios

### **❌ Don'ts:**
1. **Don't forget to acknowledge messages** (ack/nack)
2. **Don't create too many connections/channels** per service
3. **Don't ignore resource alarms** and monitoring alerts
4. **Don't process messages synchronously** without timeouts
5. **Don't use auto-ack** for critical message processing
6. **Don't skip dead letter queue configuration**
7. **Don't ignore cluster partition scenarios**
8. **Don't forget to implement message deduplication**
9. **Don't use transient queues** for persistent data
10. **Don't skip load testing** with realistic message volumes

---

**🎯 Remember: RabbitMQ is powerful but requires careful configuration and monitoring for production reliability!**