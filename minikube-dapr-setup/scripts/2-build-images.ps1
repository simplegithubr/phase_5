# Build Docker Images for Phase 5 Services
# Windows PowerShell

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Building Phase 5 Docker Images" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Set Minikube Docker environment
Write-Host "Setting Minikube Docker environment..." -ForegroundColor Yellow
& minikube -p minikube docker-env --shell powershell | Invoke-Expression

Write-Host "✓ Docker environment configured for Minikube" -ForegroundColor Green
Write-Host ""

# Build Notification Service
Write-Host "Building notification-service..." -ForegroundColor Yellow
Set-Location -Path "..\services\notification-service"
docker build -t notification-service:latest .
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Failed to build notification-service" -ForegroundColor Red
    exit 1
}
Write-Host "✓ notification-service built" -ForegroundColor Green
Write-Host ""

# Build Recurring Task Service
Write-Host "Building recurring-task-service..." -ForegroundColor Yellow
Set-Location -Path "..\recurring-task-service"
docker build -t recurring-task-service:latest .
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Failed to build recurring-task-service" -ForegroundColor Red
    exit 1
}
Write-Host "✓ recurring-task-service built" -ForegroundColor Green
Write-Host ""

# Build Audit Log Service
Write-Host "Building audit-log-service..." -ForegroundColor Yellow
Set-Location -Path "..\audit-log-service"
docker build -t audit-log-service:latest .
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Failed to build audit-log-service" -ForegroundColor Red
    exit 1
}
Write-Host "✓ audit-log-service built" -ForegroundColor Green
Write-Host ""

# Return to scripts directory
Set-Location -Path "..\..\scripts"

# Verify images
Write-Host "Verifying Docker images..." -ForegroundColor Yellow
docker images | Select-String "notification-service|recurring-task-service|audit-log-service"

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "All Images Built Successfully!" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Next step: Deploy Phase 5 services" -ForegroundColor Yellow
Write-Host "Run: .\deploy-phase5.ps1" -ForegroundColor White
Write-Host ""
