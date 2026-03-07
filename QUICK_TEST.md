# Quick Testing Reference

## 🚀 Quick Start Testing

### Test 1: Single Order via API Gateway (30 seconds)
```bash
curl -X POST http://localhost:8080/orders \
  -H "Content-Type: application/json" \
  -d '{"orderId": "Q1", "item": "Laptop", "quantity": 1}'

# Wait 2 seconds
sleep 2

# Check results
tail -2 /tmp/inventory-service.log | grep "Inventory"
tail -2 /tmp/billing-service.log | grep "Invoice"
```

**Expected Output:**
```
Inventory Updated for order: {"orderId": "Q1", "item": "Laptop", "quantity": 1}
Invoice generated for order: {"orderId": "Q1", "item": "Laptop", "quantity": 1}
```

---

### Test 2: Run Full Test Suite (2 minutes)
```bash
cd /home/ayyash/CTSE_Lab6
bash test_services.sh
```

---

### Test 3: Manual Multi-Order Test
```bash
# Create 3 orders
for i in {1..3}; do
  echo "Creating Order $i..."
  curl -s -X POST http://localhost:8080/orders \
    -H "Content-Type: application/json" \
    -d "{\"orderId\": \"M-$i\", \"item\": \"Item $i\", \"quantity\": $i}"
  sleep 2
done

# View all results
echo ""
echo "=== INVENTORY RESULTS ==="
tail -5 /tmp/inventory-service.log | grep "Inventory"

echo ""
echo "=== BILLING RESULTS ==="
tail -5 /tmp/billing-service.log | grep "Invoice"
```

---

## 📊 Testing Scenarios

### Scenario 1: Happy Path ✅
1. POST order to API Gateway
2. Order published to Kafka
3. Both consumers receive message
4. Both log their processing

**Command:**
```bash
curl -X POST http://localhost:8080/orders \
  -H "Content-Type: application/json" \
  -d '{"orderId": "HappyPath", "item": "Test", "quantity": 1}'
```

---

### Scenario 2: High Volume ⚡
1. Send 10 orders rapidly
2. Verify all are processed

**Command:**
```bash
for i in {1..10}; do
  curl -s -X POST http://localhost:8080/orders \
    -H "Content-Type: application/json" \
    -d "{\"orderId\": \"HV-$i\", \"item\": \"Item\", \"quantity\": 1}" &
done
wait
sleep 3
echo "Messages in Kafka:" && wc -l /tmp/inventory-service.log
```

---

### Scenario 3: Direct Service Call ➡️
Bypass API Gateway, call Order Service directly

**Command:**
```bash
curl -X POST http://localhost:8081/orders \
  -H "Content-Type: application/json" \
  -d '{"orderId": "DirectCall", "item": "Direct", "quantity": 1}'
```

---

## 🔍 Debugging Commands

### Check if Services Are Running
```bash
ps aux | grep "spring-boot:run" | grep -v grep
```

### Check Specific Port
```bash
# Is API Gateway listening?
curl -v http://localhost:8080

# Is Order Service listening?
curl -v http://localhost:8081

# Is Inventory Service listening?
curl -v http://localhost:8082

# Is Billing Service listening?
curl -v http://localhost:8083
```

### View Live Logs (Real-time)
```bash
# Terminal 1: Order Service
tail -f /tmp/order-service.log

# Terminal 2: Inventory Service
tail -f /tmp/inventory-service.log

# Terminal 3: Billing Service
tail -f /tmp/billing-service.log

# Terminal 4: API Gateway
tail -f /tmp/api-gateway.log
```

### Check Kafka Connectivity
```bash
# Verify Kafka is running
docker ps | grep kafka

# List topics
kafka-topics --list --bootstrap-server localhost:9092

# Describe order-topic
kafka-topics --describe --topic order-topic --bootstrap-server localhost:9092

# View messages
kafka-console-consumer --bootstrap-server localhost:9092 \
  --topic order-topic \
  --from-beginning \
  --max-messages 5
```

### Check Consumer Groups
```bash
# List all consumer groups
kafka-consumer-groups --list --bootstrap-server localhost:9092

# Check inventory consumer group
kafka-consumer-groups --describe --group inventory-group --bootstrap-server localhost:9092

# Check billing consumer group
kafka-consumer-groups --describe --group billing-group --bootstrap-server localhost:9092
```

---

## ✅ Success Indicators

### API Gateway Response
```
HTTP/1.1 200 OK
Order Created & Event Published
```

### Inventory Service Log
```
Inventory Updated for order: {...JSON...}
```

### Billing Service Log
```
Invoice generated for order: {...JSON...}
```

### Kafka Log (order-topic)
```
{"orderId": "...", "item": "...", "quantity": ...}
```

---

## ❌ Troubleshooting

### Problem: No Response from API Gateway
```bash
# Check if API Gateway is running
curl -v http://localhost:8080

# View gateway logs
tail -50 /tmp/api-gateway.log

# Restart gateway
pkill -f "api-gateway"
cd /home/ayyash/CTSE_Lab6/api-gateway
bash mvnw spring-boot:run > /tmp/api-gateway.log 2>&1 &
```

### Problem: Order Created but Consumers Not Receiving
```bash
# Check if Kafka is running
docker ps | grep kafka

# Verify consumers are subscribed
kafka-consumer-groups --describe --group inventory-group --bootstrap-server localhost:9092
kafka-consumer-groups --describe --group billing-group --bootstrap-server localhost:9092

# Check service logs for errors
tail /tmp/inventory-service.log | grep -i "error\|exception"
tail /tmp/billing-service.log | grep -i "error\|exception"
```

### Problem: Service Connection Errors
```bash
# Check if all required ports are listening
netstat -tuln | grep -E "8080|8081|8082|8083|9092"

# Port 8080: API Gateway
# Port 8081: Order Service
# Port 8082: Inventory Service
# Port 8083: Billing Service
# Port 9092: Kafka
```

---

## 📝 Test Case Examples

### Test Case 1: Basic Order
```json
{
  "orderId": "TC-001",
  "item": "MacBook Pro",
  "quantity": 1
}
```

### Test Case 2: Multiple Items
```json
{
  "orderId": "TC-002",
  "item": "iPhone 15",
  "quantity": 5
}
```

### Test Case 3: Large Order
```json
{
  "orderId": "TC-003",
  "item": "iPad",
  "quantity": 100
}
```

### Test Case 4: Special Characters
```json
{
  "orderId": "TC-004",
  "item": "Product with & special < chars >",
  "quantity": 10
}
```

---

## 🎯 Complete E2E Test in One Command

```bash
# Start services, wait, test, and show results
echo "Testing..." && \
curl -s -X POST http://localhost:8080/orders \
  -H "Content-Type: application/json" \
  -d '{"orderId": "E2E-TEST", "item": "Test", "quantity": 1}' && \
sleep 2 && \
echo -e "\n\n=== RESULTS ===" && \
echo "Inventory:" && tail -1 /tmp/inventory-service.log && \
echo "Billing:" && tail -1 /tmp/billing-service.log
```

**One-liner to run everything:**
```bash
curl -X POST http://localhost:8080/orders -H "Content-Type: application/json" -d '{"orderId": "QUICK", "item": "Test", "quantity": 1}' && sleep 2 && echo "=== INVENTORY ===" && tail -1 /tmp/inventory-service.log && echo "=== BILLING ===" && tail -1 /tmp/billing-service.log
```

---

## 📌 Useful Aliases

Add to your `.bashrc`:
```bash
alias test-order='curl -X POST http://localhost:8080/orders -H "Content-Type: application/json" -d '"'"'{"orderId": "TEST", "item": "Test", "quantity": 1}'"'"''

alias check-inventory='tail -3 /tmp/inventory-service.log | grep Inventory'

alias check-billing='tail -3 /tmp/billing-service.log | grep Invoice'

alias full-test='bash /home/ayyash/CTSE_Lab6/test_services.sh'
```

Then just type:
```bash
test-order
check-inventory
check-billing
full-test
```

---

## Summary

| Test | Command | Time |
|------|---------|------|
| Quick Test | `curl ... & sleep 2 & check logs` | 30s |
| Full Suite | `bash test_services.sh` | 2min |
| Multiple Orders | `for loop + sleep + check` | 1min |
| Kafka Check | `kafka-topics / kafka-consumer-groups` | 10s |
