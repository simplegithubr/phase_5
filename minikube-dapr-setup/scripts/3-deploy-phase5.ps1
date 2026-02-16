# Deploy Phase 5 Services to Minikube
# Windows PowerShell

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Deploying Phase 5 Services" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Step 1: Deploy Dapr Components
Write-Host "Step 1: Deploying Dapr Components..." -ForegroundColor Yellow
Write-Host ""

Write-Host "Applying Kafka Pub/Sub component..." -ForegroundColor White
kubectl apply -f ..\dapr-components\pubsub-kafka.yaml
Write-Host "✓ Kafka Pub/Sub component deployed" -ForegroundColor Green

Write-Host "Applying Postgres State Store component..." -ForegroundColor White
kubectl apply -f ..\dapr-components\statestore-postgres.yaml
Write-Host "✓ Postgres State Store component deployed" -ForegroundColor Green

Write-Host "Applying Cron Binding component..." -ForegroundColor White
kubectl apply -f ..\dapr-components\cron-binding.yaml
Write-Host "✓ Cron Binding component deployed" -ForegroundColor Green

Write-Host "Applying Kubernetes Secrets Store component..." -ForegroundColor White
kubectl apply -f ..\dapr-components\secretstore-kubernetes.yaml
Write-Host "✓ Kubernetes Secrets Store component deployed" -ForegroundColor Green

Write-Host ""

# Step 2: Deploy Infrastructure (Kafka, Postgres)
Write-Host "Step 2: Deploying Infrastructure..." -ForegroundColor Yellow
Write-Host ""

Write-Host "Deploying Kafka (Redpanda)..." -ForegroundColor White
kubectl apply -f ..\charts\phase5\kafka.yaml
Write-Host "✓ Kafka deployed" -ForegroundColor Green

Write-Host "Deploying Postgres..." -ForegroundColor White
kubectl apply -f ..\charts\phase5\postgres.yaml
Write-Host "✓ Postgres deployed" -ForegroundColor Green

Write-Host ""
Write-Host "Waiting for infrastructure to be ready (30 seconds)..." -ForegroundColor White
Start-Sleep -Seconds 30

# Step 3: Deploy Phase 5 Services
Write-Host "Step 3: Deploying Phase 5 Services..." -ForegroundColor Yellow
Write-Host ""

Write-Host "Deploying notification-service..." -ForegroundColor White
kubectl apply -f ..\charts\phase5\notification-service.yaml
Write-Host "✓ notification-service deployed" -ForegroundColor Green

Write-Host "Deploying recurring-task-service..." -ForegroundColor White
kubectl apply -f ..\charts\phase5\recurring-task-service.yaml
Write-Host "✓ recurring-task-service deployed" -ForegroundColor Green

Write-Host "Deploying audit-log-service..." -ForegroundColor White
kubectl apply -f ..\charts\phase5\audit-log-service.yaml
Write-Host "✓ audit-log-service deployed" -ForegroundColor Green

Write-Host ""
Write-Host "Waiting for services to be ready (30 seconds)..." -ForegroundColor White
Start-Sleep -Seconds 30

# Step 4: Verify Deployment
Write-Host "Step 4: Verifying Deployment..." -ForegroundColor Yellow
Write-Host ""

Write-Host "All Pods:" -ForegroundColor White
kubectl get pods

Write-Host ""
Write-Host "All Services:" -ForegroundColor White
kubectl get services

Write-Host ""
Write-Host "Dapr Components:" -ForegroundColor White
kubectl get components

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Phase 5 Deployment Complete!" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Yellow
Write-Host "1. Check pod status: kubectl get pods" -ForegroundColor White
Write-Host "2. View logs: kubectl logs <pod-name> -c <container-name>" -ForegroundColor White
Write-Host "3. Test services: .\test-phase5.ps1" -ForegroundColor White
Write-Host ""
