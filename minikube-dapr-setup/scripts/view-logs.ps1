# View Logs for Phase 5 Services
# Windows PowerShell

param(
    [string]$Service = "all",
    [switch]$Follow
)

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Phase 5 Service Logs" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

$followFlag = if ($Follow) { "-f" } else { "--tail=50" }

switch ($Service) {
    "notification" {
        Write-Host "Notification Service Logs:" -ForegroundColor Yellow
        kubectl logs -l app=notification-service -c notification-service $followFlag
    }
    "recurring" {
        Write-Host "Recurring Task Service Logs:" -ForegroundColor Yellow
        kubectl logs -l app=recurring-task-service -c recurring-task-service $followFlag
    }
    "audit" {
        Write-Host "Audit Log Service Logs:" -ForegroundColor Yellow
        kubectl logs -l app=audit-log-service -c audit-log-service $followFlag
    }
    "kafka" {
        Write-Host "Kafka Logs:" -ForegroundColor Yellow
        kubectl logs -l app=kafka $followFlag
    }
    "dapr" {
        Write-Host "Dapr Sidecar Logs (notification-service):" -ForegroundColor Yellow
        kubectl logs -l app=notification-service -c daprd $followFlag
    }
    "all" {
        Write-Host "All Service Logs (last 20 lines each):" -ForegroundColor Yellow
        Write-Host ""

        Write-Host "=== Notification Service ===" -ForegroundColor Cyan
        kubectl logs -l app=notification-service -c notification-service --tail=20

        Write-Host ""
        Write-Host "=== Recurring Task Service ===" -ForegroundColor Cyan
        kubectl logs -l app=recurring-task-service -c recurring-task-service --tail=20

        Write-Host ""
        Write-Host "=== Audit Log Service ===" -ForegroundColor Cyan
        kubectl logs -l app=audit-log-service -c audit-log-service --tail=20
    }
    default {
        Write-Host "Usage: .\view-logs.ps1 -Service <notification|recurring|audit|kafka|dapr|all> [-Follow]" -ForegroundColor Yellow
        Write-Host ""
        Write-Host "Examples:" -ForegroundColor White
        Write-Host "  .\view-logs.ps1 -Service notification" -ForegroundColor Gray
        Write-Host "  .\view-logs.ps1 -Service audit -Follow" -ForegroundColor Gray
        Write-Host "  .\view-logs.ps1 -Service all" -ForegroundColor Gray
    }
}

Write-Host ""
