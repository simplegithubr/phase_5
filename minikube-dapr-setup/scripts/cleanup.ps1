# Cleanup Phase 5 Deployment
# Windows PowerShell

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Cleaning Up Phase 5 Deployment" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "WARNING: This will delete all Phase 5 services and components!" -ForegroundColor Red
$confirmation = Read-Host "Are you sure you want to continue? (yes/no)"

if ($confirmation -ne "yes") {
    Write-Host "Cleanup cancelled" -ForegroundColor Yellow
    exit 0
}

Write-Host ""

# Delete Phase 5 Services
Write-Host "Deleting Phase 5 Services..." -ForegroundColor Yellow
kubectl delete -f ..\charts\phase5\notification-service.yaml --ignore-not-found=true
kubectl delete -f ..\charts\phase5\recurring-task-service.yaml --ignore-not-found=true
kubectl delete -f ..\charts\phase5\audit-log-service.yaml --ignore-not-found=true
Write-Host "✓ Services deleted" -ForegroundColor Green

# Delete Infrastructure
Write-Host "Deleting Infrastructure..." -ForegroundColor Yellow
kubectl delete -f ..\charts\phase5\kafka.yaml --ignore-not-found=true
kubectl delete -f ..\charts\phase5\postgres.yaml --ignore-not-found=true
Write-Host "✓ Infrastructure deleted" -ForegroundColor Green

# Delete Dapr Components
Write-Host "Deleting Dapr Components..." -ForegroundColor Yellow
kubectl delete -f ..\dapr-components\pubsub-kafka.yaml --ignore-not-found=true
kubectl delete -f ..\dapr-components\statestore-postgres.yaml --ignore-not-found=true
kubectl delete -f ..\dapr-components\cron-binding.yaml --ignore-not-found=true
kubectl delete -f ..\dapr-components\secretstore-kubernetes.yaml --ignore-not-found=true
Write-Host "✓ Dapr components deleted" -ForegroundColor Green

Write-Host ""
Write-Host "Waiting for resources to be deleted..." -ForegroundColor White
Start-Sleep -Seconds 10

# Verify cleanup
Write-Host ""
Write-Host "Remaining Phase 5 resources:" -ForegroundColor Yellow
kubectl get pods,services,components | Select-String "notification|recurring|audit|kafka|postgres"

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Cleanup Complete!" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "To redeploy, run: .\deploy-phase5.ps1" -ForegroundColor Yellow
Write-Host ""
