#!/bin/bash
# Phase 5 Verification Script
# Tests all consumer services and their integration

echo "=========================================="
echo "Phase 5 Consumer Services Verification"
echo "=========================================="
echo ""

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test counter
PASSED=0
FAILED=0

# Function to test endpoint
test_endpoint() {
    local name=$1
    local url=$2
    local expected=$3

    echo -n "Testing $name... "
    response=$(curl -s -o /dev/null -w "%{http_code}" $url 2>/dev/null)

    if [ "$response" = "$expected" ]; then
        echo -e "${GREEN}✓ PASS${NC} (HTTP $response)"
        ((PASSED++))
    else
        echo -e "${RED}✗ FAIL${NC} (Expected $expected, got $response)"
        ((FAILED++))
    fi
}

# Function to check if service is running
check_service() {
    local service=$1
    echo -n "Checking if $service is running... "

    if docker ps | grep -q $service; then
        echo -e "${GREEN}✓ Running${NC}"
        ((PASSED++))
        return 0
    else
        echo -e "${RED}✗ Not running${NC}"
        ((FAILED++))
        return 1
    fi
}

echo "1. Checking Docker Containers"
echo "------------------------------"
check_service "notification-service"
check_service "recurring-task-service"
check_service "audit-log-service"
check_service "kafka"
echo ""

echo "2. Testing Health Endpoints"
echo "----------------------------"
test_endpoint "Notification Service Health" "http://localhost:8001/health" "200"
test_endpoint "Recurring Task Service Health" "http://localhost:8002/health" "200"
test_endpoint "Audit Log Service Health" "http://localhost:8003/health" "200"
echo ""

echo "3. Testing Dapr Subscriptions"
echo "------------------------------"
test_endpoint "Notification Service Subscribe" "http://localhost:8001/dapr/subscribe" "200"
test_endpoint "Recurring Task Service Subscribe" "http://localhost:8002/dapr/subscribe" "200"
test_endpoint "Audit Log Service Subscribe" "http://localhost:8003/dapr/subscribe" "200"
echo ""

echo "4. Testing Audit Log API"
echo "------------------------"
test_endpoint "Audit Logs Query" "http://localhost:8003/audit-logs" "200"
test_endpoint "Audit Logs Stats" "http://localhost:8003/audit-logs/stats" "200"
echo ""

echo "5. Checking Service Logs"
echo "------------------------"
echo "Notification Service (last 5 lines):"
docker logs notification-service --tail 5 2>/dev/null || echo "  No logs available"
echo ""
echo "Recurring Task Service (last 5 lines):"
docker logs recurring-task-service --tail 5 2>/dev/null || echo "  No logs available"
echo ""
echo "Audit Log Service (last 5 lines):"
docker logs audit-log-service --tail 5 2>/dev/null || echo "  No logs available"
echo ""

echo "=========================================="
echo "Verification Summary"
echo "=========================================="
echo -e "Tests Passed: ${GREEN}$PASSED${NC}"
echo -e "Tests Failed: ${RED}$FAILED${NC}"
echo ""

if [ $FAILED -eq 0 ]; then
    echo -e "${GREEN}✓ All tests passed! Phase 5 is working correctly.${NC}"
    exit 0
else
    echo -e "${YELLOW}⚠ Some tests failed. Check the output above for details.${NC}"
    echo ""
    echo "Common fixes:"
    echo "  - Ensure services are running: docker-compose -f docker-compose.phase5.yml up -d"
    echo "  - Check logs: docker-compose -f docker-compose.phase5.yml logs"
    echo "  - Rebuild images: ./build_phase5_images.sh"
    exit 1
fi
