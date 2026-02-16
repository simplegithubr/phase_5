# Phase 5 Deployment Script - Run after Docker Desktop restart
# This script deploys the complete Phase 5 architecture with all fixes applied

$ErrorActionPreference = "Stop"

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "Phase 5 Deployment Script" -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host ""

function Print-Status {
    param($Message)
    Write-Host "✓ $Message" -ForegroundColor Green
}

function Print-Warning {
    param($Message)
    Write-Host "⚠ $Message" -ForegroundColor Yellow
}

function Print-Error {
    param($Message)
    Write-Host "✗ $Message" -ForegroundColor Red
}

# Step 1: Clean up existing Minikube
Write-Host "Step 1: Cleaning up existing Minikube cluster..." -ForegroundColor White
try {
    minikube delete --all --purge 2>$null
} catch {
    # Ignore errors if Minikube doesn't exist
}
Print-Status "Minikube cleaned up"
Write-Host ""

# Step 2: Start fresh Minikube
Write-Host "Step 2: Starting fresh Minikube cluster..." -ForegroundColor White
minikube start
if ($LASTEXITCODE -eq 0) {
    Print-Status "Minikube started successfully"
} else {
    Print-Error "Failed to start Minikube"
    exit 1
}
Write-Host ""

# Step 3: Verify cluster is healthy
Write-Host "Step 3: Verifying Kubernetes cluster..." -ForegroundColor White
kubectl get nodes
if ($LASTEXITCODE -eq 0) {
    Print-Status "Kubernetes cluster is healthy"
} else {
    Print-Error "Kubernetes cluster is not responding"
    exit 1
}
Write-Host ""

# Step 4: Install Dapr
Write-Host "Step 4: Installing Dapr on Kubernetes..." -ForegroundColor White
dapr init -k
Print-Status "Dapr installation initiated"
Write-Host ""

# Step 5: Wait for Dapr to be ready
Write-Host "Step 5: Waiting for Dapr to be ready (this may take 2-3 minutes)..." -ForegroundColor White
kubectl wait --for=condition=ready pod -l app=dapr-operator -n dapr-system --timeout=180s
if ($LASTEXITCODE -eq 0) {
    Print-Status "Dapr is ready"
} else {
    Print-Warning "Dapr readiness check timed out, continuing anyway..."
}
Write-Host ""

# Step 6: Verify Dapr installation
Write-Host "Step 6: Verifying Dapr installation..." -ForegroundColor White
kubectl get pods -n dapr-system
Print-Status "Dapr system pods listed above"
Write-Host ""

# Step 7: Apply Dapr components
Write-Host "Step 7: Applying Dapr Kafka pubsub component..." -ForegroundColor White
kubectl apply -f .\dapr\components\pubsub.yaml
Print-Status "Dapr components applied"
Write-Host ""

# Step 8: Verify Dapr components
Write-Host "Step 8: Verifying Dapr components..." -ForegroundColor White
kubectl get components -A
Print-Status "Dapr components listed above"
Write-Host ""

# Step 9: Deploy infrastructure (Postgres)
Write-Host "Step 9: Deploying Postgres database..." -ForegroundColor White
kubectl apply -f .\k8s\database-deployment.yaml
Print-Status "Postgres deployment created"
Write-Host ""

# Step 10: Wait for Postgres
Write-Host "Step 10: Waiting for Postgres to be ready..." -ForegroundColor White
kubectl wait --for=condition=ready pod -l app=postgres -n default --timeout=120s
if ($LASTEXITCODE -eq 0) {
    Print-Status "Postgres is ready"
} else {
    Print-Warning "Postgres readiness check timed out, continuing anyway..."
}
Write-Host ""

# Step 11: Create backend secrets
Write-Host "Step 11: Creating backend secrets..." -ForegroundColor White
kubectl apply -f .\k8s\todo-backend-secrets.yaml
Print-Status "Backend secrets created"
Write-Host ""

# Step 12: Deploy Phase 5 services
Write-Host "Step 12: Deploying Phase 5 services..." -ForegroundColor White
Write-Host "  - Deploying backend..."
kubectl apply -f .\k8s\backend-deployment.yaml
Write-Host "  - Deploying frontend..."
kubectl apply -f .\k8s\frontend-deployment.yaml
Write-Host "  - Deploying WebSocket service..."
kubectl apply -f .\k8s\websocket-service-deployment.yaml
Write-Host "  - Deploying notification service..."
kubectl apply -f .\k8s\notification-service-deployment.yaml
Write-Host "  - Deploying recurring task service..."
kubectl apply -f .\k8s\recurring-task-service-deployment.yaml
Write-Host "  - Deploying audit log service..."
kubectl apply -f .\k8s\audit-log-service-deployment.yaml
Print-Status "All Phase 5 services deployed"
Write-Host ""

# Step 13: Wait for pods to start
Write-Host "Step 13: Waiting for pods to start (30 seconds)..." -ForegroundColor White
Start-Sleep -Seconds 30
Print-Status "Wait complete"
Write-Host ""

# Step 14: Check pod status
Write-Host "Step 14: Checking pod status..." -ForegroundColor White
Write-Host "==========================================" -ForegroundColor Cyan
kubectl get pods -n default
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host ""

# Step 15: Check for any issues
Write-Host "Step 15: Checking for pod issues..." -ForegroundColor White
$PendingPods = (kubectl get pods -n default --field-selector=status.phase=Pending --no-headers 2>$null | Measure-Object).Count
$FailedPods = (kubectl get pods -n default --field-selector=status.phase=Failed --no-headers 2>$null | Measure-Object).Count

if ($PendingPods -gt 0) {
    Print-Warning "$PendingPods pod(s) are still Pending"
}

if ($FailedPods -gt 0) {
    Print-Error "$FailedPods pod(s) have Failed"
}

$RunningPods = (kubectl get pods -n default --no-headers 2>$null | Select-String "Running" | Measure-Object).Count
Print-Status "$RunningPods pod(s) are Running"
Write-Host ""

# Step 16: Verify Dapr sidecars
Write-Host "Step 16: Verifying Dapr sidecars..." -ForegroundColor White
Write-Host "Pods with Dapr sidecars (should show 2/2 READY):"
kubectl get pods -n default -o wide | Select-String -Pattern "backend|websocket|notification|recurring|audit" | Select-String -Pattern "NAME" -NotMatch
Write-Host ""

# Step 17: Get service URLs
Write-Host "Step 17: Getting service URLs..." -ForegroundColor White
Write-Host "==========================================" -ForegroundColor Cyan
minikube service list
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host ""

# Final summary
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "Phase 5 Deployment Complete!" -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Yellow
Write-Host "1. Verify all pods show 2/2 READY (for Dapr-enabled services)"
Write-Host "2. Test backend: kubectl port-forward svc/todo-backend-service 8000:8000"
Write-Host "3. Check logs: kubectl logs -l app=notification-service -c notification-service --tail=20"
Write-Host ""
Write-Host "To verify event flow:" -ForegroundColor Yellow
Write-Host "  kubectl logs -l app=notification-service -c notification-service -f"
Write-Host ""
Write-Host "For troubleshooting:" -ForegroundColor Yellow
Write-Host "  kubectl describe pod <pod-name> -n default"
Write-Host "  kubectl logs <pod-name> -c <container-name> -n default"
Write-Host ""
Print-Status "Deployment script completed successfully!"
