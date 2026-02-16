# Test Phase 5 Services
# Windows PowerShell

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Testing Phase 5 Services" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Step 1: Check Pod Status
Write-Host "Step 1: Checking Pod Status..." -ForegroundColor Yellow
Write-Host ""

$pods = kubectl get pods -o json | ConvertFrom-Json
$phase5Pods = $pods.items | Where-Object { $_.metadata.name -match "notification|recurring|audit|kafka|postgres" }

foreach ($pod in $phase5Pods) {
    $name = $pod.metadata.name
    $status = $pod.status.phase

    if ($status -eq "Running") {
        Write-Host "✓ $name : Running" -ForegroundColor Green
    } else {
        Write-Host "✗ $name : $status" -ForegroundColor Red
    }
}

Write-Host ""

# Step 2: Test Health Endpoints
Write-Host "Step 2: Testing Health Endpoints..." -ForegroundColor Yellow
Write-Host ""

# Port forward notification service
Write-Host "Testing notification-service..." -ForegroundColor White
$notificationPod = kubectl get pods -l app=notification-service -o jsonpath='{.items[0].metadata.name}'
if ($notificationPod) {
    Start-Job -ScriptBlock { kubectl port-forward $args[0] 8001:8001 } -ArgumentList $notificationPod | Out-Null
    Start-Sleep -Seconds 3

    try {
        $response = Invoke-RestMethod -Uri "http://localhost:8001/health" -Method Get -TimeoutSec 5
        if ($response.status -eq "healthy") {
            Write-Host "✓ notification-service is healthy" -ForegroundColor Green
        }
    } catch {
        Write-Host "✗ notification-service health check failed" -ForegroundColor Red
    }

    Get-Job | Stop-Job
    Get-Job | Remove-Job
}

Write-Host ""

# Port forward recurring-task service
Write-Host "Testing recurring-task-service..." -ForegroundColor White
$recurringPod = kubectl get pods -l app=recurring-task-service -o jsonpath='{.items[0].metadata.name}'
if ($recurringPod) {
    Start-Job -ScriptBlock { kubectl port-forward $args[0] 8002:8002 } -ArgumentList $recurringPod | Out-Null
    Start-Sleep -Seconds 3

    try {
        $response = Invoke-RestMethod -Uri "http://localhost:8002/health" -Method Get -TimeoutSec 5
        if ($response.status -eq "healthy") {
            Write-Host "✓ recurring-task-service is healthy" -ForegroundColor Green
        }
    } catch {
        Write-Host "✗ recurring-task-service health check failed" -ForegroundColor Red
    }

    Get-Job | Stop-Job
    Get-Job | Remove-Job
}

Write-Host ""

# Port forward audit-log service
Write-Host "Testing audit-log-service..." -ForegroundColor White
$auditPod = kubectl get pods -l app=audit-log-service -o jsonpath='{.items[0].metadata.name}'
if ($auditPod) {
    Start-Job -ScriptBlock { kubectl port-forward $args[0] 8003:8003 } -ArgumentList $auditPod | Out-Null
    Start-Sleep -Seconds 3

    try {
        $response = Invoke-RestMethod -Uri "http://localhost:8003/health" -Method Get -TimeoutSec 5
        if ($response.status -eq "healthy") {
            Write-Host "✓ audit-log-service is healthy" -ForegroundColor Green
        }
    } catch {
        Write-Host "✗ audit-log-service health check failed" -ForegroundColor Red
    }

    Get-Job | Stop-Job
    Get-Job | Remove-Job
}

Write-Host ""

# Step 3: Check Dapr Components
Write-Host "Step 3: Checking Dapr Components..." -ForegroundColor Yellow
Write-Host ""

$components = kubectl get components -o json | ConvertFrom-Json
foreach ($comp in $components.items) {
    $name = $comp.metadata.name
    Write-Host "✓ Component: $name" -ForegroundColor Green
}

Write-Host ""

# Step 4: View Service Logs
Write-Host "Step 4: Recent Service Logs..." -ForegroundColor Yellow
Write-Host ""

Write-Host "notification-service logs:" -ForegroundColor White
kubectl logs -l app=notification-service -c notification-service --tail=5

Write-Host ""
Write-Host "recurring-task-service logs:" -ForegroundColor White
kubectl logs -l app=recurring-task-service -c recurring-task-service --tail=5

Write-Host ""
Write-Host "audit-log-service logs:" -ForegroundColor White
kubectl logs -l app=audit-log-service -c audit-log-service --tail=5

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Testing Complete!" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "To send test events, run: .\send-test-event.ps1" -ForegroundColor Yellow
Write-Host ""
