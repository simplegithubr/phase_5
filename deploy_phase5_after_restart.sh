#!/bin/bash
# Phase 5 Deployment Script - Run after Docker Desktop restart
# This script deploys the complete Phase 5 architecture with all fixes applied

set -e  # Exit on any error

echo "=========================================="
echo "Phase 5 Deployment Script"
echo "=========================================="
echo ""

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Function to print status
print_status() {
    echo -e "${GREEN}✓${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

# Step 1: Clean up existing Minikube
echo "Step 1: Cleaning up existing Minikube cluster..."
minikube delete --all --purge 2>/dev/null || true
print_status "Minikube cleaned up"
echo ""

# Step 2: Start fresh Minikube
echo "Step 2: Starting fresh Minikube cluster..."
minikube start
print_status "Minikube started successfully"
echo ""

# Step 3: Verify cluster is healthy
echo "Step 3: Verifying Kubernetes cluster..."
kubectl get nodes
if [ $? -eq 0 ]; then
    print_status "Kubernetes cluster is healthy"
else
    print_error "Kubernetes cluster is not responding"
    exit 1
fi
echo ""

# Step 4: Install Dapr
echo "Step 4: Installing Dapr on Kubernetes..."
dapr init -k
print_status "Dapr installation initiated"
echo ""

# Step 5: Wait for Dapr to be ready
echo "Step 5: Waiting for Dapr to be ready (this may take 2-3 minutes)..."
kubectl wait --for=condition=ready pod -l app=dapr-operator -n dapr-system --timeout=180s
if [ $? -eq 0 ]; then
    print_status "Dapr is ready"
else
    print_warning "Dapr readiness check timed out, continuing anyway..."
fi
echo ""

# Step 6: Verify Dapr installation
echo "Step 6: Verifying Dapr installation..."
kubectl get pods -n dapr-system
print_status "Dapr system pods listed above"
echo ""

# Step 7: Apply Dapr components
echo "Step 7: Applying Dapr Kafka pubsub component..."
kubectl apply -f ./dapr/components/pubsub.yaml
print_status "Dapr components applied"
echo ""

# Step 8: Verify Dapr components
echo "Step 8: Verifying Dapr components..."
kubectl get components -A
print_status "Dapr components listed above"
echo ""

# Step 9: Deploy infrastructure (Postgres)
echo "Step 9: Deploying Postgres database..."
kubectl apply -f ./k8s/database-deployment.yaml
print_status "Postgres deployment created"
echo ""

# Step 10: Wait for Postgres
echo "Step 10: Waiting for Postgres to be ready..."
kubectl wait --for=condition=ready pod -l app=postgres -n default --timeout=120s
if [ $? -eq 0 ]; then
    print_status "Postgres is ready"
else
    print_warning "Postgres readiness check timed out, continuing anyway..."
fi
echo ""

# Step 11: Create backend secrets
echo "Step 11: Creating backend secrets..."
kubectl apply -f ./k8s/todo-backend-secrets.yaml
print_status "Backend secrets created"
echo ""

# Step 12: Deploy Phase 5 services
echo "Step 12: Deploying Phase 5 services..."
echo "  - Deploying backend..."
kubectl apply -f ./k8s/backend-deployment.yaml
echo "  - Deploying frontend..."
kubectl apply -f ./k8s/frontend-deployment.yaml
echo "  - Deploying WebSocket service..."
kubectl apply -f ./k8s/websocket-service-deployment.yaml
echo "  - Deploying notification service..."
kubectl apply -f ./k8s/notification-service-deployment.yaml
echo "  - Deploying recurring task service..."
kubectl apply -f ./k8s/recurring-task-service-deployment.yaml
echo "  - Deploying audit log service..."
kubectl apply -f ./k8s/audit-log-service-deployment.yaml
print_status "All Phase 5 services deployed"
echo ""

# Step 13: Wait for pods to start
echo "Step 13: Waiting for pods to start (30 seconds)..."
sleep 30
print_status "Wait complete"
echo ""

# Step 14: Check pod status
echo "Step 14: Checking pod status..."
echo "=========================================="
kubectl get pods -n default
echo "=========================================="
echo ""

# Step 15: Check for any issues
echo "Step 15: Checking for pod issues..."
PENDING_PODS=$(kubectl get pods -n default --field-selector=status.phase=Pending --no-headers 2>/dev/null | wc -l)
FAILED_PODS=$(kubectl get pods -n default --field-selector=status.phase=Failed --no-headers 2>/dev/null | wc -l)

if [ "$PENDING_PODS" -gt 0 ]; then
    print_warning "$PENDING_PODS pod(s) are still Pending"
fi

if [ "$FAILED_PODS" -gt 0 ]; then
    print_error "$FAILED_PODS pod(s) have Failed"
fi

# Count ready pods
READY_PODS=$(kubectl get pods -n default --no-headers 2>/dev/null | grep -c "Running" || echo "0")
print_status "$READY_PODS pod(s) are Running"
echo ""

# Step 16: Verify Dapr sidecars
echo "Step 16: Verifying Dapr sidecars..."
echo "Pods with Dapr sidecars (should show 2/2 READY):"
kubectl get pods -n default -o wide | grep -E "backend|websocket|notification|recurring|audit" | grep -v "NAME"
echo ""

# Step 17: Get service URLs
echo "Step 17: Getting service URLs..."
echo "=========================================="
minikube service list
echo "=========================================="
echo ""

# Final summary
echo "=========================================="
echo "Phase 5 Deployment Complete!"
echo "=========================================="
echo ""
echo "Next steps:"
echo "1. Verify all pods show 2/2 READY (for Dapr-enabled services)"
echo "2. Test backend: kubectl port-forward svc/todo-backend-service 8000:8000"
echo "3. Check logs: kubectl logs -l app=notification-service -c notification-service --tail=20"
echo ""
echo "To verify event flow:"
echo "  kubectl logs -l app=notification-service -c notification-service -f"
echo ""
echo "For troubleshooting:"
echo "  kubectl describe pod <pod-name> -n default"
echo "  kubectl logs <pod-name> -c <container-name> -n default"
echo ""
print_status "Deployment script completed successfully!"
