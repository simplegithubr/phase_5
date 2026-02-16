# Send Test Event via Dapr Pub/Sub
# Windows PowerShell

param(
    [string]$EventType = "task.created",
    [string]$UserId = "test-user-123",
    [int]$TaskId = 101
)

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Sending Test Event to Kafka via Dapr" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Event payload
$eventPayload = @{
    event_type = $EventType
    user_id = $UserId
    task_id = $TaskId
    title = "Test Task from PowerShell"
    description = "This is a test task created via Dapr Pub/Sub"
    timestamp = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ss.fffZ")
    priority = "high"
} | ConvertTo-Json

Write-Host "Event Payload:" -ForegroundColor Yellow
Write-Host $eventPayload -ForegroundColor White
Write-Host ""

# Find a pod with Dapr sidecar to publish event
$notificationPod = kubectl get pods -l app=notification-service -o jsonpath='{.items[0].metadata.name}'

if (-not $notificationPod) {
    Write-Host "ERROR: No notification-service pod found" -ForegroundColor Red
    exit 1
}

Write-Host "Publishing event via pod: $notificationPod" -ForegroundColor Yellow
Write-Host ""

# Publish event using Dapr sidecar
$publishCommand = @"
curl -X POST http://localhost:3500/v1.0/publish/kafka-pubsub/task-events \
  -H 'Content-Type: application/json' \
  -d '$($eventPayload -replace "'", "'\''")'
"@

kubectl exec $notificationPod -c daprd -- sh -c $publishCommand

if ($LASTEXITCODE -eq 0) {
    Write-Host ""
    Write-Host "✓ Event published successfully!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Check service logs to verify event delivery:" -ForegroundColor Yellow
    Write-Host "  kubectl logs -l app=notification-service -c notification-service -f" -ForegroundColor White
    Write-Host "  kubectl logs -l app=audit-log-service -c audit-log-service -f" -ForegroundColor White
} else {
    Write-Host ""
    Write-Host "✗ Failed to publish event" -ForegroundColor Red
}

Write-Host ""
