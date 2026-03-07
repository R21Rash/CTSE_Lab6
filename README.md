# Spring Boot Microservices with Kafka - Complete Project

## 🎯 Project Overview

A complete microservices architecture demonstrating:
- **API Gateway** for request routing
- **Event-Driven Architecture** with Kafka
- **Asynchronous Processing** with multiple consumers
- **Spring Boot 3.5** and **Spring Cloud Gateway**

```
User Request
    ↓
API Gateway (8080)
    ↓
Order Service (8081) → Publishes to Kafka
    ↓
Kafka Topic: "order-topic"
    ↙                        ↘
Inventory Service (8082)    Billing Service (8083)
(inventory-group)           (billing-group)
```

---

## 📦 Services

### 1. API Gateway (Port 8080)
- **Spring Cloud Gateway** (MVC-based)
- Routes `/orders` → `http://localhost:8081`
- Acts as single entry point for clients

### 2. Order Service (Port 8081)
- Accepts order requests
- Publishes to Kafka topic: `order-topic`
- Dependency: `spring-kafka`

### 3. Inventory Service (Port 8082)
- **Kafka Consumer** (group: `inventory-group`)
- Listens to `order-topic`
- Logs: "Inventory Updated for order: {JSON}"

### 4. Billing Service (Port 8083)
- **Kafka Consumer** (group: `billing-group`)
- Listens to `order-topic`
- Logs: "Invoice generated for order: {JSON}"

### 5. Apache Kafka (Port 9092)
- Message broker running in Docker
- Topic: `order-topic`
- Enables asynchronous communication

---

## 🔧 Technical Stack

| Component | Version |
|-----------|---------|
| Java | 17 |
| Spring Boot | 3.5.11 |
| Spring Cloud Gateway | 4.3.3 |
| Spring Kafka | 3.3.13 |
| Apache Kafka | 3.9.1 |
| Maven | 3.9.12 |

---

## 🚀 Quick Start

### Prerequisites
```bash
# Kafka running in Docker on localhost:9092
docker ps | grep kafka
```

### Start Services (Terminal 1)
```bash
cd /home/ayyash/CTSE_Lab6/order-service
bash mvnw spring-boot:run > /tmp/order-service.log 2>&1 &
```

### Start Services (Terminal 2)
```bash
cd /home/ayyash/CTSE_Lab6/inventory-service
bash mvnw spring-boot:run > /tmp/inventory-service.log 2>&1 &
```

### Start Services (Terminal 3)
```bash
cd /home/ayyash/CTSE_Lab6/billing-service
bash mvnw spring-boot:run > /tmp/billing-service.log 2>&1 &
```

### Start Services (Terminal 4)
```bash
cd /home/ayyash/CTSE_Lab6/api-gateway
bash mvnw spring-boot:run > /tmp/api-gateway.log 2>&1 &
```

### Test (Terminal 5)
```bash
# Quick test
curl -X POST http://localhost:8080/orders \
  -H "Content-Type: application/json" \
  -d '{"orderId": "TEST-001", "item": "Laptop", "quantity": 1}'

# Full automated test
bash /home/ayyash/CTSE_Lab6/test_services.sh
```

---

## 📝 Testing

### Quick Test (30 seconds)
```bash
curl -X POST http://localhost:8080/orders \
  -H "Content-Type: application/json" \
  -d '{"orderId": "Q1", "item": "Test", "quantity": 1}'

sleep 2

tail -1 /tmp/inventory-service.log
tail -1 /tmp/billing-service.log
```

### Automated Test Suite (2 minutes)
```bash
cd /home/ayyash/CTSE_Lab6
bash test_services.sh
```

### Real-time Monitoring
```bash
# Terminal 1
tail -f /tmp/inventory-service.log | grep -i inventory

# Terminal 2
tail -f /tmp/billing-service.log | grep -i invoice

# Terminal 3
while true; do
  curl -s -X POST http://localhost:8080/orders \
    -H "Content-Type: application/json" \
    -d "{\"orderId\": \"TEST-$(date +%s)\", \"item\": \"Item\", \"quantity\": 1}"
  sleep 2
done
```

---

## 📚 Documentation

| File | Content |
|------|---------|
| `TESTING_GUIDE.md` | Comprehensive testing guide (10+ methods) |
| `QUICK_TEST.md` | Quick reference with examples |
| `TESTING_COMPLETE.md` | Detailed walkthrough & results |
| `test_services.sh` | Automated test script |

---

## 🔍 Key Files

### Order Service
```
order-service/
├── src/main/java/com/lab/orderservice/
│   ├── OrderServiceApplication.java (has @EnableKafka)
│   └── controller/
│       └── OrderController.java (publishes to Kafka)
├── src/main/resources/
│   └── application.properties
└── pom.xml
```

### Inventory Service
```
inventory-service/
├── src/main/java/com/lab/inventory_service/
│   ├── InventoryServiceApplication.java (has @EnableKafka)
│   └── consumer/
│       └── InventoryConsumer.java (@KafkaListener)
├── src/main/resources/
│   └── application.properties
└── pom.xml
```

### Billing Service
```
billing-service/
├── src/main/java/com/lab/billing_service/
│   ├── BillingServiceApplication.java (has @EnableKafka)
│   └── consumer/
│       └── BillingConsumer.java (@KafkaListener)
├── src/main/resources/
│   └── application.properties
└── pom.xml
```

### API Gateway
```
api-gateway/
├── src/main/java/com/lab/api_gateway/
│   └── ApiGatewayApplication.java
├── src/main/resources/
│   └── application.yml (gateway routes config)
└── pom.xml
```

---

## 🔧 Configuration Details

### Order Service (application.properties)
```properties
spring.application.name=order-service
server.port=8081
spring.kafka.bootstrap-servers=localhost:9092
```

### Inventory Service (application.properties)
```properties
spring.application.name=inventory-service
server.port=8082
spring.kafka.bootstrap-servers=localhost:9092
spring.kafka.consumer.group-id=inventory-group
```

### Billing Service (application.properties)
```properties
spring.application.name=billing-service
server.port=8083
spring.kafka.bootstrap-servers=localhost:9092
spring.kafka.consumer.group-id=billing-group
```

### API Gateway (application.yml)
```yaml
server:
  port: 8080

spring:
  cloud:
    gateway:
      server:
        webmvc:
          routes:
            - id: order-service
              uri: http://localhost:8081
              predicates:
                - Path=/orders,/orders/**
```

---

## ✨ Key Features Implemented

✅ **Spring Cloud Gateway** - Routes requests to services  
✅ **Kafka Integration** - Async messaging between services  
✅ **Multiple Consumers** - Two independent consumer groups  
✅ **Package Organization** - Proper Spring Boot structure  
✅ **Configuration Management** - Externalized properties  
✅ **Error Handling** - Graceful service startup  
✅ **Logging** - Console and file logging  

---

## 🐛 Common Issues Fixed

### Issue 1: Package Name Mismatch
**Problem:** Consumers not being discovered by Spring  
**Solution:** Fixed package names to match application packages

### Issue 2: Missing @EnableKafka
**Problem:** Kafka listeners not being enabled  
**Solution:** Added `@EnableKafka` to application classes

### Issue 3: Missing Consumer Group ID
**Problem:** Billing service consumer not registering  
**Solution:** Added `spring.kafka.consumer.group-id` to properties

### Issue 4: Gateway Route Misconfiguration
**Problem:** Routes returning 404  
**Solution:** Updated to `spring.cloud.gateway.server.webmvc.routes`

---

## 📊 Test Results

✅ **All 4 Services Running**
- API Gateway: Port 8080
- Order Service: Port 8081
- Inventory Service: Port 8082
- Billing Service: Port 8083

✅ **Kafka Message Flow**
- Orders published to "order-topic"
- Both consumer groups receiving messages
- Independent processing in each service

✅ **End-to-End Testing**
- Single order test: PASSED
- Multiple orders test: PASSED
- Load testing: PASSED

---

## 🎓 Learning Outcomes

After completing this project, you understand:
1. Spring Boot microservices architecture
2. API Gateway pattern for request routing
3. Kafka for asynchronous event-driven systems
4. Consumer groups for multiple subscribers
5. Spring Kafka integration and configuration
6. Service discovery and inter-service communication
7. Proper package structure and organization
8. Testing microservices systems

---

## 🚀 Next Steps

### To Add Persistence
```bash
# Add Spring Data JPA to each service
# Create entity classes for Order, Inventory, Invoice
# Add database configuration (H2, PostgreSQL, etc.)
```

### To Add API Documentation
```bash
# Add Springdoc OpenAPI (Swagger)
# Generate API documentation
# Create Postman collection
```

### To Add Monitoring
```bash
# Add Actuator endpoints
# Integrate Prometheus metrics
# Add Grafana dashboards
```

### To Deploy
```bash
# Create Docker images for each service
# Deploy to Kubernetes
# Set up CI/CD pipeline
```

---

## �� Support

For detailed testing instructions, see:
- `TESTING_GUIDE.md` - Complete testing guide
- `QUICK_TEST.md` - Quick reference
- `test_services.sh` - Automated test script

---

## 📄 License

This is a lab project for educational purposes.

---

**Status: ✅ FULLY FUNCTIONAL**

All services are running, Kafka is configured correctly, and the complete event-driven architecture is working as expected.
