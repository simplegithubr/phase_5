# Complete Phase 5 Deployment - All Steps
# Windows PowerShell

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Complete Phase 5 Deployment" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "This script will:" -ForegroundColor Yellow
Write-Host "1. Setup Minikube and Dapr" -ForegroundColor White
Write-Host "2. Build Docker images" -ForegroundColor White
Write-Host "3. Deploy Phase 5 services" -ForegroundColor White
Write-Host "4. Test deployment" -ForegroundColor White
Write-Host ""

$confirmation = Read-Host "Continue? (yes/no)"
if ($confirmation -ne "yes") {
    Write-Host "Deployment cancelled" -ForegroundColor Yellow
    exit 0
}

Write-Host ""

# Step 1: Setup Minikube and Dapr
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "STEP 1: Setup Minikube and Dapr" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
& .\1-setup-minikube-dapr.ps1
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Setup failed" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "Press Enter to continue to Step 2..."
Read-Host

# Step 2: Build Images
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "STEP 2: Build Docker Images" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
& .\2-build-images.ps1
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Build failed" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "Press Enter to continue to Step 3..."
Read-Host

# Step 3: Deploy Services
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "STEP 3: Deploy Phase 5 Services" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
& .\3-deploy-phase5.ps1
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Deployment failed" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "Press Enter to continue to Step 4..."
Read-Host

# Step 4: Test Deployment
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "STEP 4: Test Deployment" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
& .\4-test-phase5.ps1

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Complete Deployment Finished!" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Phase 5 is now running on Minikube with Dapr!" -ForegroundColor Green
Write-Host ""
Write-Host "Useful commands:" -ForegroundColor Yellow
Write-Host "  View logs: .\view-logs.ps1 -Service <service-name>" -ForegroundColor White
Write-Host "  Send test event: .\send-test-event.ps1" -ForegroundColor White
Write-Host "  Cleanup: .\cleanup.ps1" -ForegroundColor White
Write-Host ""
