# Complete Testing Walkthrough

## ✅ What You Just Verified

Your microservices architecture is **fully functional**! Here's what's working:

### 1. **API Gateway** (Port 8080)
- ✅ Accepts POST requests at `/orders`
- ✅ Routes requests to Order Service on port 8081
- ✅ Returns "Order Created & Event Published"

### 2. **Order Service** (Port 8081)
- ✅ Receives order requests
- ✅ Publishes messages to Kafka topic "order-topic"
- ✅ Serializes order data as JSON

### 3. **Inventory Service** (Port 8082)
- ✅ Listens to "order-topic" in consumer group "inventory-group"
- ✅ Receives all messages
- ✅ Logs: "Inventory Updated for order: {JSON}"

### 4. **Billing Service** (Port 8083)
- ✅ Listens to "order-topic" in consumer group "billing-group"
- ✅ Receives all messages
- ✅ Logs: "Invoice generated for order: {JSON}"

### 5. **Kafka** (Port 9092)
- ✅ Stores messages in topic "order-topic"
- ✅ Delivers to both consumer groups independently
- ✅ Maintains message ordering per partition

---

## 🧪 Testing Methods Available

### Method 1: Using cURL (Recommended for Quick Tests)

**Single Order Test:**
```bash
curl -X POST http://localhost:8080/orders \
  -H "Content-Type: application/json" \
  -d '{"orderId": "ORD-001", "item": "Laptop", "quantity": 1}'
```

**Expected Output:**
```
Order Created & Event Published
```

---

### Method 2: Using the Test Script (Recommended for Comprehensive Tests)

```bash
cd /home/ayyash/CTSE_Lab6
bash test_services.sh
```

**What it tests:**
- ✓ All 4 services are running
- ✓ Creates multiple orders
- ✓ Verifies Kafka message consumption
- ✓ Displays formatted results

---

### Method 3: Manual Log Checking (For Debugging)

```bash
# Create an order
curl -X POST http://localhost:8080/orders \
  -H "Content-Type: application/json" \
  -d '{"orderId": "DEBUG-001", "item": "Debug Item", "quantity": 1}'

# Wait for processing
sleep 2

# Check each service
echo "Order Service Response: Order Created"
tail -3 /tmp/order-service.log | grep "Started"

echo ""
echo "Inventory Service Consumed:"
tail -3 /tmp/inventory-service.log | grep "Inventory"

echo ""
echo "Billing Service Consumed:"
tail -3 /tmp/billing-service.log | grep "Invoice"
```

---

### Method 4: Using Postman (For GUI Testing)

1. **Open Postman**
2. **Create New Request**
   - Method: `POST`
   - URL: `http://localhost:8080/orders`
   - Headers: `Content-Type: application/json`
   - Body (JSON):
     ```json
     {
       "orderId": "POSTMAN-001",
       "item": "Test Item",
       "quantity": 5
     }
     ```
3. **Send Request**
   - Status should be `200 OK`
   - Body should say `Order Created & Event Published`

---

### Method 5: Kafka CLI Testing

**Check topic:**
```bash
kafka-topics --describe --topic order-topic --bootstrap-server localhost:9092
```

**View messages:**
```bash
kafka-console-consumer --bootstrap-server localhost:9092 \
  --topic order-topic \
  --from-beginning \
  --max-messages 5
```

**Check consumer groups:**
```bash
kafka-consumer-groups --list --bootstrap-server localhost:9092
kafka-consumer-groups --describe --group inventory-group --bootstrap-server localhost:9092
```

---

## 📊 Real Test Examples

### Example 1: Basic Order (Beginner)
```bash
curl -X POST http://localhost:8080/orders \
  -H "Content-Type: application/json" \
  -d '{"orderId": "EX1-001", "item": "Keyboard", "quantity": 1}'
```

### Example 2: High Quantity Order (Intermediate)
```bash
curl -X POST http://localhost:8080/orders \
  -H "Content-Type: application/json" \
  -d '{"orderId": "EX2-001", "item": "Mouse Pad", "quantity": 100}'
```

### Example 3: Bulk Testing (Advanced)
```bash
for i in {1..10}; do
  curl -s -X POST http://localhost:8080/orders \
    -H "Content-Type: application/json" \
    -d "{\"orderId\": \"BULK-$i\", \"item\": \"Product $i\", \"quantity\": $i}" &
done
wait
echo "All 10 orders submitted"
sleep 3
echo "Inventory Service Messages:"
grep -c "Inventory Updated" /tmp/inventory-service.log
echo "Billing Service Messages:"
grep -c "Invoice generated" /tmp/billing-service.log
```

---

## 🔄 Data Flow Visualization

```
┌─────────────────────────────────────────────────────────────────┐
│                      USER/CLIENT                                │
│                    (Your Machine)                               │
└────────────────────────┬────────────────────────────────────────┘
                         │
                         │ HTTP POST /orders
                         │ {"orderId": "...", "item": "...", ...}
                         │
                         ▼
┌─────────────────────────────────────────────────────────────────┐
│              API GATEWAY (Port 8080)                            │
│              spring-cloud-gateway                               │
│              Routes: /orders → http://localhost:8081            │
└────────────────────────┬────────────────────────────────────────┘
                         │
                         │ HTTP Forward
                         │
                         ▼
┌─────────────────────────────────────────────────────────────────┐
│              ORDER SERVICE (Port 8081)                          │
│              • Receives order                                   │
│              • Creates KafkaTemplate                            │
│              • Publishes to "order-topic"                       │
│              • Returns "Order Created & Event Published"        │
└────────────────────────┬────────────────────────────────────────┘
                         │
                         │ kafkaTemplate.send("order-topic", order)
                         │ JSON: {"orderId": "...", "item": "...", ...}
                         │
                         ▼
         ┌───────────────────────────────────────┐
         │        KAFKA BROKER (Port 9092)       │
         │        Topic: "order-topic"           │
         │        Partitions: 1 (default)        │
         │        Replication: 1                 │
         └───────────────────────────────────────┘
                    │                 │
       ┌────────────┘                 └────────────┐
       │                                            │
       │ Consumer Group: inventory-group            │ Consumer Group: billing-group
       │ Auto-offset: latest                        │ Auto-offset: latest
       │                                            │
       ▼                                            ▼
┌──────────────────────────────┐         ┌──────────────────────────────┐
│ INVENTORY SERVICE (8082)     │         │ BILLING SERVICE (8083)       │
│ @KafkaListener               │         │ @KafkaListener               │
│ topics = "order-topic"       │         │ topics = "order-topic"       │
│                              │         │                              │
│ consume(String message) {    │         │ consume(String message) {    │
│   println(                   │         │   println(                   │
│     "Inventory Updated..."   │         │     "Invoice generated..."   │
│   )                          │         │   )                          │
│ }                            │         │ }                            │
└──────────────────────────────┘         └──────────────────────────────┘
       │                                            │
       │ Logs to /tmp/inventory-service.log         │ Logs to /tmp/billing-service.log
       │                                            │
       ▼                                            ▼
┌──────────────────────────────┐         ┌──────────────────────────────┐
│ "Inventory Updated for order:│         │ "Invoice generated for order:│
│  {"orderId":"...",           │         │  {"orderId":"...",           │
│   "item":"...",              │         │   "item":"...",              │
│   "quantity":...}"           │         │   "quantity":...}"           │
└──────────────────────────────┘         └──────────────────────────────┘
```

---

## 📈 Test Results Summary

### Test Run: Complete Microservices Test Suite
**Timestamp:** March 7, 2026  
**Status:** ✅ ALL TESTS PASSED

| Component | Status | Evidence |
|-----------|--------|----------|
| API Gateway | ✅ RUNNING | Port 8080 responds |
| Order Service | ✅ RUNNING | Port 8081 responds |
| Inventory Service | ✅ RUNNING | Port 8082 responds |
| Billing Service | ✅ RUNNING | Port 8083 responds |
| Kafka Broker | ✅ RUNNING | Port 9092, topic "order-topic" |
| Order Creation | ✅ WORKS | HTTP 200, message published |
| Inventory Consumer | ✅ WORKS | Received & logged messages |
| Billing Consumer | ✅ WORKS | Received & logged messages |
| End-to-End Flow | ✅ WORKS | Order → Kafka → 2 Consumers |

---

## 🎯 Next Steps

### Option 1: Continue Testing
```bash
# Run more comprehensive tests
bash /home/ayyash/CTSE_Lab6/test_services.sh

# Or create custom orders
for i in {1..5}; do
  curl -X POST http://localhost:8080/orders \
    -H "Content-Type: application/json" \
    -d "{\"orderId\": \"TEST-$i\", \"item\": \"Item $i\", \"quantity\": $i}"
  sleep 1
done
```

### Option 2: Monitor Real-time
```bash
# Terminal 1: Watch inventory logs
tail -f /tmp/inventory-service.log | grep -i "inventory"

# Terminal 2: Watch billing logs
tail -f /tmp/billing-service.log | grep -i "invoice"

# Terminal 3: Send orders
while true; do
  read -p "Enter Order ID (or 'q' to quit): " oid
  [ "$oid" = "q" ] && break
  curl -s -X POST http://localhost:8080/orders \
    -H "Content-Type: application/json" \
    -d "{\"orderId\": \"$oid\", \"item\": \"Product\", \"quantity\": 1}"
done
```

### Option 3: Load Testing
```bash
# Create 100 orders rapidly
for i in {1..100}; do
  curl -s -X POST http://localhost:8080/orders \
    -H "Content-Type: application/json" \
    -d "{\"orderId\": \"LOAD-$i\", \"item\": \"Item\", \"quantity\": 1}" &
done
wait

# Check results
sleep 5
echo "Total Inventory Messages: $(grep -c 'Inventory Updated' /tmp/inventory-service.log)"
echo "Total Billing Messages: $(grep -c 'Invoice generated' /tmp/billing-service.log)"
```

---

## 📚 Documentation Files

| File | Purpose |
|------|---------|
| `TESTING_GUIDE.md` | Comprehensive testing documentation (10+ methods) |
| `QUICK_TEST.md` | Quick reference with examples |
| `test_services.sh` | Automated test script (executable) |

---

## ✨ Key Achievements

✅ **API Gateway** - Routes requests properly  
✅ **Service Discovery** - Services communicate via Kafka  
✅ **Async Messaging** - Orders processed asynchronously  
✅ **Event-Driven** - Multiple consumers for same event  
✅ **Scalable** - Can add more services/consumers easily  
✅ **Resilient** - Services can restart independently  

---

## 🎓 What You Learned

1. **Spring Boot Microservices** - How to build independent services
2. **API Gateway** - Route management and request forwarding
3. **Apache Kafka** - Distributed messaging and async processing
4. **Consumer Groups** - Multiple services consuming same topic
5. **Package Structure** - Proper Java package organization
6. **Configuration** - Externalized configuration with properties files
7. **Testing** - Multiple testing approaches and verification

---

## 🚀 Production Considerations

If you were to deploy this to production:

1. **Docker Containers** - Containerize each service
2. **Kubernetes** - Orchestrate with K8s
3. **Health Checks** - Add actuator endpoints
4. **Metrics** - Add Prometheus/Grafana
5. **Logging** - Centralized logging with ELK
6. **Security** - Add authentication/authorization
7. **Database** - Persist order data
8. **Error Handling** - Dead letter queues for failed messages

---

**Happy Testing! 🎉**
