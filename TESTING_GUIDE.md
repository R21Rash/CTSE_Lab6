# Microservices Testing Guide

## Architecture Overview
```
API Gateway (8080) 
    ↓
Order Service (8081) → Kafka Topic: "order-topic"
                         ↙                          ↘
                   Inventory Service (8082)   Billing Service (8083)
```

## 1. Using cURL (Command Line)

### Test 1: Create an Order (via API Gateway)
```bash
curl -X POST http://localhost:8080/orders \
  -H "Content-Type: application/json" \
  -d '{"orderId": "ORD-001", "item": "Laptop", "quantity": 1}'
```

**Expected Response:**
```
Order Created & Event Published
```

**Expected Console Output (Order Service):**
```
OrderServiceApplication: Started OrderServiceApplication in X seconds
```

**Expected Logs (Kafka listeners):**
- Inventory Service: `Inventory Updated for order: {"orderId": "ORD-001", ...}`
- Billing Service: `Invoice generated for order: {"orderId": "ORD-001", ...}`

---

### Test 2: Direct Order Service (Bypass Gateway)
```bash
curl -X POST http://localhost:8081/orders \
  -H "Content-Type: application/json" \
  -d '{"orderId": "ORD-002", "item": "iPhone", "quantity": 2}'
```

---

### Test 3: Multiple Orders
```bash
for i in {1..3}; do
  curl -X POST http://localhost:8080/orders \
    -H "Content-Type: application/json" \
    -d "{\"orderId\": \"ORD-00$i\", \"item\": \"Product $i\", \"quantity\": $i}"
  sleep 1
done
```

---

## 2. Using Postman/Insomnia

### Setup Request
**Method:** POST  
**URL:** `http://localhost:8080/orders`  
**Headers:**
```
Content-Type: application/json
```

**Body (JSON):**
```json
{
  "orderId": "ORD-003",
  "item": "iPad",
  "quantity": 5
}
```

**Expected Status:** 200 OK  
**Expected Response:** Order Created & Event Published

---

## 3. Checking Logs in Real Time

### View Order Service Logs
```bash
tail -f /tmp/order-service.log | grep -E "Started|Order|Error"
```

### View Inventory Service Logs
```bash
tail -f /tmp/inventory-service.log | grep -i "inventory"
```

### View Billing Service Logs
```bash
tail -f /tmp/billing-service.log | grep -i "invoice"
```

### View All Service Logs in Parallel
```bash
# Terminal 1
tail -f /tmp/order-service.log

# Terminal 2
tail -f /tmp/inventory-service.log

# Terminal 3
tail -f /tmp/billing-service.log
```

---

## 4. Comprehensive Testing Script

Save this as `test_services.sh`:

```bash
#!/bin/bash

echo "======================================"
echo "Microservices Testing Suite"
echo "======================================"
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if services are running
check_service() {
    local port=$1
    local name=$2
    
    if curl -s http://localhost:$port > /dev/null 2>&1; then
        echo -e "${GREEN}✓${NC} $name is running on port $port"
    else
        echo -e "${RED}✗${NC} $name is NOT running on port $port"
    fi
}

echo "Checking Services:"
check_service 8080 "API Gateway"
check_service 8081 "Order Service"
check_service 8082 "Inventory Service"
check_service 8083 "Billing Service"

echo ""
echo "======================================"
echo "Test 1: Create Order via API Gateway"
echo "======================================"
ORDER_RESPONSE=$(curl -s -X POST http://localhost:8080/orders \
  -H "Content-Type: application/json" \
  -d '{"orderId": "TEST-001", "item": "Test Laptop", "quantity": 1}')

echo "Response: $ORDER_RESPONSE"
if [[ "$ORDER_RESPONSE" == *"Order Created"* ]]; then
    echo -e "${GREEN}✓ Order created successfully${NC}"
else
    echo -e "${RED}✗ Order creation failed${NC}"
fi

echo ""
echo "======================================"
echo "Waiting for Kafka consumers to process..."
echo "======================================"
sleep 3

echo ""
echo "======================================"
echo "Test 2: Check Consumer Logs"
echo "======================================"

echo ""
echo "Inventory Service Logs (last 3 lines):"
tail -3 /tmp/inventory-service.log | grep -i "inventory" || echo "No inventory logs found"

echo ""
echo "Billing Service Logs (last 3 lines):"
tail -3 /tmp/billing-service.log | grep -i "invoice" || echo "No billing logs found"

echo ""
echo "======================================"
echo "Test 3: Create Another Order"
echo "======================================"
curl -s -X POST http://localhost:8080/orders \
  -H "Content-Type: application/json" \
  -d '{"orderId": "TEST-002", "item": "Test Phone", "quantity": 2}'

sleep 2

echo ""
echo "======================================"
echo "Testing Complete!"
echo "======================================"
```

**Run it:**
```bash
chmod +x test_services.sh
./test_services.sh
```

---

## 5. Kafka Verification

### Check if Message is in Kafka Topic
```bash
# List all topics
kafka-topics --list --bootstrap-server localhost:9092

# Check topic details
kafka-topics --describe --topic order-topic --bootstrap-server localhost:9092

# View messages in topic (last 10 messages)
kafka-console-consumer --bootstrap-server localhost:9092 \
  --topic order-topic \
  --from-beginning \
  --max-messages 10
```

---

## 6. Service Health Checks

### Check Order Service is Running
```bash
curl -i http://localhost:8081/orders
```

### Check Inventory Service is Running
```bash
curl -i http://localhost:8082/actuator/health
```

### Check Billing Service is Running
```bash
curl -i http://localhost:8083/actuator/health
```

### Check API Gateway is Running
```bash
curl -i http://localhost:8080/actuator/health
```

---

## 7. Complete End-to-End Test Flow

```bash
#!/bin/bash

# Step 1: Stop all services
echo "Stopping services..."
pkill -f "spring-boot:run"
sleep 3

# Step 2: Start services
echo "Starting services..."
cd /home/ayyash/CTSE_Lab6/order-service && bash mvnw spring-boot:run > /tmp/order-service.log 2>&1 &
cd /home/ayyash/CTSE_Lab6/inventory-service && bash mvnw spring-boot:run > /tmp/inventory-service.log 2>&1 &
cd /home/ayyash/CTSE_Lab6/billing-service && bash mvnw spring-boot:run > /tmp/billing-service.log 2>&1 &
cd /home/ayyash/CTSE_Lab6/api-gateway && bash mvnw spring-boot:run > /tmp/api-gateway.log 2>&1 &

# Step 3: Wait for services to start
echo "Waiting for services to start (20 seconds)..."
sleep 20

# Step 4: Test
echo "Creating test order..."
curl -X POST http://localhost:8080/orders \
  -H "Content-Type: application/json" \
  -d '{"orderId": "E2E-TEST", "item": "Test Product", "quantity": 1}'

# Step 5: Check results
sleep 3
echo ""
echo "=== ORDER SERVICE ==="
tail -5 /tmp/order-service.log | grep -i "started\|error"

echo ""
echo "=== INVENTORY SERVICE ==="
tail -10 /tmp/inventory-service.log | grep -i "inventory"

echo ""
echo "=== BILLING SERVICE ==="
tail -10 /tmp/billing-service.log | grep -i "invoice"
```

---

## 8. Expected Test Results

### ✅ Success Scenario
1. Create order via `curl` → Returns **"Order Created & Event Published"**
2. Order Service logs show **"Started OrderServiceApplication"**
3. Kafka message published to **"order-topic"**
4. Inventory Service logs show **"Inventory Updated for order: {JSON}"**
5. Billing Service logs show **"Invoice generated for order: {JSON}"**

### ❌ Failure Scenarios

**Problem:** No response from API Gateway
```bash
curl: (7) Failed to connect to localhost port 8080
```
**Solution:** Check if API Gateway is running
```bash
ps aux | grep api-gateway
tail /tmp/api-gateway.log
```

---

**Problem:** Order created but consumers not receiving messages
```
[No "Inventory Updated" or "Invoice generated" logs]
```
**Solution:** Check Kafka connection
```bash
# Verify Kafka is running
docker ps | grep kafka

# Check consumer logs
tail /tmp/inventory-service.log | grep "Subscribed\|Error"
```

---

**Problem:** Services can't communicate
```
Connection refused / Timeout
```
**Solution:** Verify all ports are available
```bash
netstat -tuln | grep -E "8080|8081|8082|8083|9092"
```

---

## 9. Metrics & Monitoring

### Check Active Consumers
```bash
kafka-consumer-groups --list --bootstrap-server localhost:9092
kafka-consumer-groups --describe --group inventory-group --bootstrap-server localhost:9092
kafka-consumer-groups --describe --group billing-group --bootstrap-server localhost:9092
```

### View Consumer Lag
```bash
kafka-consumer-groups --describe --group inventory-group --bootstrap-server localhost:9092 | grep -i lag
```

---

## 10. Quick Start Testing

```bash
# 1. Create 1 order
curl -X POST http://localhost:8080/orders -H "Content-Type: application/json" -d '{"orderId": "Q1", "item": "Item1", "quantity": 1}' && sleep 2

# 2. View all logs at once
echo "=== INVENTORY ===" && tail -2 /tmp/inventory-service.log | tail -1
echo "=== BILLING ===" && tail -2 /tmp/billing-service.log | tail -1
```

---

## Summary

✅ **Working Correctly When You See:**
- cURL returns `Order Created & Event Published`
- Inventory Service logs: `Inventory Updated for order: {...}`
- Billing Service logs: `Invoice generated for order: {...}`
- Both services process the message within 2-3 seconds
