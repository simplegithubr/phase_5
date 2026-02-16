# Complete Phase 5 Deployment Script
# Deploys all services with Dapr integration including WebSocket service

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Phase 5 Complete Deployment" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

# Check prerequisites
Write-Host "`n[1/10] Checking prerequisites..." -ForegroundColor Yellow
$prerequisites = @("minikube", "kubectl", "docker", "dapr")
foreach ($cmd in $prerequisites) {
    if (!(Get-Command $cmd -ErrorAction SilentlyContinue)) {
        Write-Host "ERROR: $cmd is not installed" -ForegroundColor Red
        exit 1
    }
}
Write-Host "✓ All prerequisites found" -ForegroundColor Green

# Start Minikube if not running
Write-Host "`n[2/10] Checking Minikube status..." -ForegroundColor Yellow
$minikubeStatus = minikube status --format='{{.Host}}'
if ($minikubeStatus -ne "Running") {
    Write-Host "Starting Minikube..." -ForegroundColor Yellow
    minikube start --cpus=4 --memory=8192
} else {
    Write-Host "✓ Minikube is running" -ForegroundColor Green
}

# Set Docker environment
Write-Host "`n[3/10] Setting Docker environment..." -ForegroundColor Yellow
& minikube -p minikube docker-env --shell powershell | Invoke-Expression
Write-Host "✓ Docker environment configured" -ForegroundColor Green

# Build WebSocket service image
Write-Host "`n[4/10] Building WebSocket service..." -ForegroundColor Yellow
Push-Location services/websocket-service
docker build -t websocket-service:latest .
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Failed to build WebSocket service" -ForegroundColor Red
    Pop-Location
    exit 1
}
Pop-Location
Write-Host "✓ WebSocket service built" -ForegroundColor Green

# Build other services (if needed)
Write-Host "`n[5/10] Building other services..." -ForegroundColor Yellow
# Backend
if (Test-Path "../../backend") {
    Push-Location ../../backend
    docker build -t backend:latest .
    Pop-Location
    Write-Host "✓ Backend built" -ForegroundColor Green
}

# Recurring task service
if (Test-Path "services/recurring-task-service") {
    Push-Location services/recurring-task-service
    docker build -t recurring-task-service:latest .
    Pop-Location
    Write-Host "✓ Recurring task service built" -ForegroundColor Green
}

# Notification service
if (Test-Path "services/notification-service") {
    Push-Location services/notification-service
    docker build -t notification-service:latest .
    Pop-Location
    Write-Host "✓ Notification service built" -ForegroundColor Green
}

# Audit log service
if (Test-Path "services/audit-log-service") {
    Push-Location services/audit-log-service
    docker build -t audit-log-service:latest .
    Pop-Location
    Write-Host "✓ Audit log service built" -ForegroundColor Green
}

# Install Dapr
Write-Host "`n[6/10] Installing Dapr..." -ForegroundColor Yellow
dapr uninstall -k
dapr init -k --wait --timeout 600
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Failed to install Dapr" -ForegroundColor Red
    exit 1
}
Write-Host "✓ Dapr installed" -ForegroundColor Green

# Deploy infrastructure (Kafka, Postgres)
Write-Host "`n[7/10] Deploying infrastructure..." -ForegroundColor Yellow
kubectl apply -f charts/phase5/kafka.yaml
kubectl apply -f charts/phase5/postgres.yaml
Write-Host "Waiting for infrastructure to be ready..."
kubectl wait --for=condition=ready pod -l app=kafka --timeout=300s
kubectl wait --for=condition=ready pod -l app=postgres --timeout=300s
Write-Host "✓ Infrastructure deployed" -ForegroundColor Green

# Deploy Dapr components
Write-Host "`n[8/10] Deploying Dapr components..." -ForegroundColor Yellow
kubectl apply -f dapr-components/pubsub-kafka.yaml
kubectl apply -f dapr-components/statestore-postgres.yaml
kubectl apply -f dapr-components/secrets-kubernetes.yaml
kubectl apply -f dapr-components/cron-binding.yaml
Write-Host "✓ Dapr components deployed" -ForegroundColor Green

# Deploy services
Write-Host "`n[9/10] Deploying services..." -ForegroundColor Yellow

# Backend
if (Test-Path "charts/phase5/backend.yaml") {
    kubectl apply -f charts/phase5/backend.yaml
    Write-Host "✓ Backend deployed" -ForegroundColor Green
}

# WebSocket service
kubectl apply -f charts/phase5/websocket-service.yaml
Write-Host "✓ WebSocket service deployed" -ForegroundColor Green

# Recurring task service
if (Test-Path "charts/phase5/recurring-task-service.yaml") {
    kubectl apply -f charts/phase5/recurring-task-service.yaml
    Write-Host "✓ Recurring task service deployed" -ForegroundColor Green
}

# Notification service
if (Test-Path "charts/phase5/notification-service.yaml") {
    kubectl apply -f charts/phase5/notification-service.yaml
    Write-Host "✓ Notification service deployed" -ForegroundColor Green
}

# Audit log service
if (Test-Path "charts/phase5/audit-log-service.yaml") {
    kubectl apply -f charts/phase5/audit-log-service.yaml
    Write-Host "✓ Audit log service deployed" -ForegroundColor Green
}

# Wait for services to be ready
Write-Host "`n[10/10] Waiting for services to be ready..." -ForegroundColor Yellow
Start-Sleep -Seconds 10
kubectl wait --for=condition=ready pod -l app=backend --timeout=300s
kubectl wait --for=condition=ready pod -l app=websocket-service --timeout=300s
Write-Host "✓ All services ready" -ForegroundColor Green

# Display service information
Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "Deployment Complete!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan

Write-Host "`nService Status:" -ForegroundColor Yellow
kubectl get pods

Write-Host "`nDapr Components:" -ForegroundColor Yellow
kubectl get components

Write-Host "`nTo access services, run:" -ForegroundColor Yellow
Write-Host "  Backend:           kubectl port-forward svc/backend 8000:8000" -ForegroundColor Cyan
Write-Host "  WebSocket:         kubectl port-forward svc/websocket-service 8004:8004" -ForegroundColor Cyan
Write-Host "  Kafka:             kubectl port-forward svc/kafka 9092:9092" -ForegroundColor Cyan
Write-Host "  Postgres:          kubectl port-forward svc/postgres 5432:5432" -ForegroundColor Cyan

Write-Host "`nTo view logs:" -ForegroundColor Yellow
Write-Host "  Backend:           kubectl logs -l app=backend -c backend -f" -ForegroundColor Cyan
Write-Host "  WebSocket:         kubectl logs -l app=websocket-service -c websocket-service -f" -ForegroundColor Cyan
Write-Host "  Dapr (Backend):    kubectl logs -l app=backend -c daprd -f" -ForegroundColor Cyan

Write-Host "`nNext steps:" -ForegroundColor Yellow
Write-Host "  1. Run the testing guide: See TESTING_GUIDE.md" -ForegroundColor Cyan
Write-Host "  2. Integrate frontend: See frontend-integration/FRONTEND_GUIDE.md" -ForegroundColor Cyan
Write-Host "  3. Update backend: See backend-integration/INTEGRATION_GUIDE.md" -ForegroundColor Cyan

Write-Host "`n========================================" -ForegroundColor Cyan
