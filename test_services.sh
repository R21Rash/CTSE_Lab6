#!/bin/bash

# Microservices Testing Script
# This script tests the complete microservices architecture

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}╔════════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║         MICROSERVICES TESTING SUITE                       ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════════════════════╝${NC}"
echo ""

# Function to check service health
check_service() {
    local port=$1
    local name=$2
    
    if timeout 2 curl -s http://localhost:$port > /dev/null 2>&1; then
        echo -e "${GREEN}✓${NC} $name (port $port) is ${GREEN}RUNNING${NC}"
        return 0
    else
        echo -e "${RED}✗${NC} $name (port $port) is ${RED}NOT RUNNING${NC}"
        return 1
    fi
}

# Function to test order creation
test_order() {
    local order_id=$1
    local item=$2
    local quantity=$3
    
    echo -e "\n${YELLOW}Creating Order:${NC}"
    echo "  Order ID: $order_id"
    echo "  Item: $item"
    echo "  Quantity: $quantity"
    
    RESPONSE=$(curl -s -X POST http://localhost:8080/orders \
      -H "Content-Type: application/json" \
      -d "{\"orderId\": \"$order_id\", \"item\": \"$item\", \"quantity\": $quantity}")
    
    echo -e "  Response: ${GREEN}$RESPONSE${NC}"
    
    if [[ "$RESPONSE" == *"Order Created"* ]]; then
        echo -e "  Status: ${GREEN}SUCCESS${NC}"
        return 0
    else
        echo -e "  Status: ${RED}FAILED${NC}"
        return 1
    fi
}

# Function to check logs
check_logs() {
    local service_name=$1
    local log_file=$2
    local search_term=$3
    local expected_text=$4
    
    echo -e "\n${YELLOW}${service_name} Logs:${NC}"
    RESULT=$(tail -5 "$log_file" | grep -i "$search_term" | tail -1)
    
    if [ -z "$RESULT" ]; then
        echo -e "  ${RED}✗ No logs found${NC}"
        return 1
    else
        echo -e "  ${GREEN}✓${NC} $RESULT"
        return 0
    fi
}

# ============================================
# SECTION 1: Service Status Check
# ============================================
echo -e "\n${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}1. CHECKING SERVICE STATUS${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"

GATEWAY_OK=0
ORDER_OK=0
INVENTORY_OK=0
BILLING_OK=0

check_service 8080 "API Gateway" && GATEWAY_OK=1 || GATEWAY_OK=0
check_service 8081 "Order Service" && ORDER_OK=1 || ORDER_OK=0
check_service 8082 "Inventory Service" && INVENTORY_OK=1 || INVENTORY_OK=0
check_service 8083 "Billing Service" && BILLING_OK=1 || BILLING_OK=0

if [ $GATEWAY_OK -eq 0 ] || [ $ORDER_OK -eq 0 ] || [ $INVENTORY_OK -eq 0 ] || [ $BILLING_OK -eq 0 ]; then
    echo -e "\n${RED}⚠ Some services are not running!${NC}"
    echo -e "Please start all services before testing."
    echo -e "See TESTING_GUIDE.md for startup instructions."
    exit 1
fi

echo -e "\n${GREEN}✓ All services are running!${NC}"

# ============================================
# SECTION 2: Test Order Creation
# ============================================
echo -e "\n${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}2. TESTING ORDER CREATION${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"

test_order "TEST-001" "Gaming Laptop" 1
sleep 2

# ============================================
# SECTION 3: Check Kafka Consumers
# ============================================
echo -e "\n${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}3. CHECKING KAFKA CONSUMERS${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"

INVENTORY_OK=0
BILLING_OK=0

check_logs "Inventory Service" "/tmp/inventory-service.log" "Inventory Updated" "Inventory" && INVENTORY_OK=1 || INVENTORY_OK=0
check_logs "Billing Service" "/tmp/billing-service.log" "Invoice generated" "Invoice" && BILLING_OK=1 || BILLING_OK=0

# ============================================
# SECTION 4: Test Multiple Orders
# ============================================
echo -e "\n${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}4. TESTING MULTIPLE ORDERS${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"

for i in {2..4}; do
    test_order "TEST-00$i" "Product $i" $i
    sleep 2
done

# ============================================
# SECTION 5: Final Results
# ============================================
echo -e "\n${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}5. FINAL TEST RESULTS${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"

echo ""
echo -e "Services Running:"
echo -e "  ${GREEN}✓${NC} API Gateway (8080)"
echo -e "  ${GREEN}✓${NC} Order Service (8081)"
echo -e "  ${GREEN}✓${NC} Inventory Service (8082)"
echo -e "  ${GREEN}✓${NC} Billing Service (8083)"

echo ""
if [ $INVENTORY_OK -eq 1 ] && [ $BILLING_OK -eq 1 ]; then
    echo -e "Message Consumption:"
    echo -e "  ${GREEN}✓${NC} Inventory Consumer (inventory-group)"
    echo -e "  ${GREEN}✓${NC} Billing Consumer (billing-group)"
    echo ""
    echo -e "${GREEN}╔════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║          ✓ ALL TESTS PASSED SUCCESSFULLY!                 ║${NC}"
    echo -e "${GREEN}╚════════════════════════════════════════════════════════════╝${NC}"
else
    echo -e "Message Consumption:"
    if [ $INVENTORY_OK -eq 1 ]; then
        echo -e "  ${GREEN}✓${NC} Inventory Consumer (inventory-group)"
    else
        echo -e "  ${RED}✗${NC} Inventory Consumer (inventory-group)"
    fi
    if [ $BILLING_OK -eq 1 ]; then
        echo -e "  ${GREEN}✓${NC} Billing Consumer (billing-group)"
    else
        echo -e "  ${RED}✗${NC} Billing Consumer (billing-group)"
    fi
    echo ""
    echo -e "${YELLOW}⚠ Some consumers are not receiving messages.${NC}"
fi

echo ""
echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo -e "\nFor more details, check:"
echo -e "  • Order Service: tail /tmp/order-service.log"
echo -e "  • Inventory Service: tail /tmp/inventory-service.log"
echo -e "  • Billing Service: tail /tmp/billing-service.log"
echo -e "  • API Gateway: tail /tmp/api-gateway.log"
echo ""
