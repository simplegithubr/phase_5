# Phase 5 Quick Reference

## 🚀 One-Command Deployment

### Complete Solution (Recommended - includes WebSocket)
```powershell
cd E:\hackthon2_all_phase\phase_5\minikube-dapr-setup
.\deploy-phase5-complete.ps1
```

### Original Deployment (without WebSocket)
```powershell
cd E:\hackthon2_all_phase\phase_5\minikube-dapr-setup\scripts
.\deploy-all.ps1
```

---

## 📚 Documentation Quick Links

- **[Complete Overview](./PHASE5_COMPLETE_SUMMARY.md)** - Architecture and features
- **[Testing Guide](./TESTING_GUIDE.md)** - Comprehensive testing
- **[Backend Integration](./backend-integration/INTEGRATION_GUIDE.md)** - Add event publishing
- **[Frontend Integration](./frontend-integration/FRONTEND_GUIDE.md)** - Add WebSocket client
- **[WebSocket Service](./services/websocket-service/WEBSOCKET_GUIDE.md)** - Real-time updates
- **[Service Invocation](./service-invocation/SERVICE_INVOCATION_GUIDE.md)** - Service-to-service calls

---

## Common Commands

### Deployment
```powershell
# Complete deployment (recommended)
.\deploy-phase5-complete.ps1

# Or step-by-step:
cd scripts
.\1-setup-minikube-dapr.ps1  # Setup Minikube and Dapr
.\2-build-images.ps1          # Build images
.\3-deploy-phase5.ps1         # Deploy services
.\4-test-phase5.ps1           # Test deployment
```

### Monitoring
```powershell
# View all pods
kubectl get pods

# View all services
kubectl get services

# View Dapr components
kubectl get components

# View logs (all services)
.\view-logs.ps1 -Service all

# View logs (specific service)
kubectl logs -l app=backend -c backend -f
kubectl logs -l app=websocket-service -c websocket-service -f
kubectl logs -l app=notification-service -c notification-service -f
kubectl logs -l app=recurring-task-service -c recurring-task-service -f
kubectl logs -l app=audit-log-service -c audit-log-service -f

# View Dapr sidecar logs
kubectl logs -l app=backend -c daprd -f
```

### Testing
```powershell
# Health checks
curl http://localhost:8000/health  # Backend
curl http://localhost:8004/health  # WebSocket
curl http://localhost:8001/health  # Notification
curl http://localhost:8002/health  # Recurring Task
curl http://localhost:8003/health  # Audit Log

# WebSocket connection (requires wscat: npm install -g wscat)
wscat -c "ws://localhost:8004/ws?user_id=test-user&token=YOUR_TOKEN"

# WebSocket stats
curl http://localhost:8004/stats

# Send test event (original script)
.\send-test-event.ps1

# Send custom event
.\send-test-event.ps1 -EventType "task.completed" -UserId "user-123" -TaskId 456

# Create a task (triggers events)
curl -X POST http://localhost:8000/api/tasks \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"title": "Test Task", "priority": "high"}'

# Complete a task (triggers recurring task creation)
curl -X PATCH http://localhost:8000/api/tasks/TASK_ID/complete \
  -H "Authorization: Bearer $TOKEN"
```

### Debugging
```powershell
# Describe pod
kubectl describe pod <pod-name>

# Get pod logs
kubectl logs <pod-name> -c <container-name>

# Get Dapr sidecar logs
kubectl logs <pod-name> -c daprd

# Execute command in pod
kubectl exec -it <pod-name> -c <container-name> -- sh

# Port forward to service
kubectl port-forward svc/<service-name> <local-port>:<service-port>
```

### Cleanup
```powershell
# Remove Phase 5 deployment
.\cleanup.ps1

# Stop Minikube
minikube stop

# Delete Minikube cluster
minikube delete

# Uninstall Dapr
dapr uninstall -k
```

---

## Event Payloads

### task.created
```json
{
  "event_type": "task.created",
  "user_id": "user-123",
  "task_id": "456",
  "title": "Buy groceries",
  "description": "Milk, eggs, bread",
  "timestamp": "2026-02-07T12:00:00.000Z",
  "priority": "high",
  "due_date": "2026-02-08T18:00:00.000Z",
  "tags": ["shopping", "urgent"]
}
```

### task.updated
```json
{
  "event_type": "task.updated",
  "user_id": "user-123",
  "task_id": "456",
  "timestamp": "2026-02-07T13:00:00.000Z",
  "updated_fields": {
    "title": "Buy groceries and snacks",
    "priority": "medium"
  }
}
```

### task.completed
```json
{
  "event_type": "task.completed",
  "user_id": "user-123",
  "task_id": "456",
  "timestamp": "2026-02-07T14:00:00.000Z",
  "completion_time": "2026-02-07T14:00:00.000Z"
}
```

### task.deleted
```json
{
  "event_type": "task.deleted",
  "user_id": "user-123",
  "task_id": "456",
  "timestamp": "2026-02-07T15:00:00.000Z"
}
```

---

## Service Endpoints

### Backend API (8000)
- `POST /api/auth/register` - Register user
- `POST /api/auth/login` - Login (get JWT token)
- `POST /api/tasks` - Create task
- `GET /api/tasks` - List tasks
- `PATCH /api/tasks/{id}` - Update task
- `PATCH /api/tasks/{id}/complete` - Complete task
- `DELETE /api/tasks/{id}` - Delete task
- `GET /health` - Health check

### WebSocket Service (8004) - NEW
- `ws://localhost:8004/ws?user_id={id}&token={jwt}` - WebSocket connection
- `GET /health` - Health check
- `GET /stats` - Connection statistics
- `POST /task-updates` - Dapr subscription endpoint

### Notification Service (8001)
- `GET /health` - Health check
- `GET /dapr/subscribe` - Subscription config
- `POST /task-events` - Event handler

### Recurring Task Service (8002)
- `GET /health` - Health check
- `GET /dapr/subscribe` - Subscription config
- `POST /task-completed` - Event handler
- `POST /cron` - Cron handler

### Audit Log Service (8003)
- `GET /health` - Health check
- `GET /dapr/subscribe` - Subscription config
- `POST /audit-event` - Event handler
- `GET /audit-logs?user_id=<id>&limit=<n>` - Query logs
- `GET /audit-logs/stats` - Get statistics

---

## 🔐 Authentication

```bash
# Register user
curl -X POST http://localhost:8000/api/auth/register \
  -H "Content-Type: application/json" \
  -d '{"email": "test@example.com", "password": "testpass123", "name": "Test User"}'

# Login (get token)
curl -X POST http://localhost:8000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email": "test@example.com", "password": "testpass123"}'

# Save token for later use
export TOKEN="your-jwt-token-here"
export USER_ID="your-user-id-here"
```

---

## Dapr Components

### kafka-pubsub
- **Type**: pubsub.kafka
- **Broker**: kafka:9092
- **Topics**:
  - `task-events` (for Phase 5 services)
  - `task-updates` (for WebSocket service)
- **Scopes**: backend, websocket-service, notification-service, recurring-task-service, audit-log-service

### statestore
- **Type**: state.postgresql
- **Connection**: postgres:5432
- **Database**: todo_db
- **Scopes**: audit-log-service, recurring-task-service

### cron-binding
- **Type**: bindings.cron
- **Schedule**: @every 1m
- **Scopes**: recurring-task-service

### kubernetes-secrets
- **Type**: secretstores.kubernetes
- **Scopes**: all

---

## Troubleshooting Quick Fixes

### Pods not starting
```powershell
kubectl describe pod <pod-name>
kubectl logs <pod-name> -c <container-name>
```

### Image pull errors
```powershell
& minikube -p minikube docker-env --shell powershell | Invoke-Expression
.\2-build-images.ps1
kubectl delete pod <pod-name>
```

### Dapr sidecar not injecting
```powershell
kubectl get pods -n dapr-system
dapr uninstall -k
dapr init -k
```

### Service can't connect to Kafka
```powershell
kubectl get pods -l app=kafka
kubectl logs -l app=kafka
kubectl delete pod -l app=kafka
```

---

## Port Forwarding

```powershell
# Backend API
kubectl port-forward svc/backend 8000:8000

# WebSocket Service (NEW)
kubectl port-forward svc/websocket-service 8004:8004

# Notification Service
kubectl port-forward svc/notification-service 8001:8001

# Recurring Task Service
kubectl port-forward svc/recurring-task-service 8002:8002

# Audit Log Service
kubectl port-forward svc/audit-log-service 8003:8003

# Kafka
kubectl port-forward svc/kafka 9092:9092

# Postgres
kubectl port-forward svc/postgres 5432:5432
```

---

## Useful kubectl Commands

```powershell
# Get all resources
kubectl get all

# Get pods with labels
kubectl get pods -l app=notification-service

# Get pod details
kubectl get pod <pod-name> -o yaml

# Get events
kubectl get events --sort-by=.metadata.creationTimestamp

# Delete pod (will restart)
kubectl delete pod <pod-name>

# Scale deployment
kubectl scale deployment <deployment-name> --replicas=2

# Restart deployment
kubectl rollout restart deployment <deployment-name>
```

---

## Success Indicators

✅ All pods show "Running" status with 2/2 containers (app + Dapr sidecar)
✅ Health checks return `{"status":"healthy"}` for all services
✅ Dapr components exist: `kubectl get components`
✅ WebSocket connection succeeds and receives "connected" message
✅ Test event appears in service logs
✅ WebSocket receives real-time task updates
✅ Recurring tasks create next task via service invocation
✅ Audit logs API returns data

---

## 🧪 Real-Time Testing Workflow

### Test WebSocket Real-Time Updates

```bash
# Terminal 1: Port forward services
kubectl port-forward svc/backend 8000:8000 &
kubectl port-forward svc/websocket-service 8004:8004 &

# Terminal 2: Connect WebSocket client
wscat -c "ws://localhost:8004/ws?user_id=$USER_ID&token=$TOKEN"
# Should see: {"type":"connected","message":"WebSocket connected successfully",...}

# Terminal 3: Create a task
curl -X POST http://localhost:8000/api/tasks \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"title": "Real-time Test Task", "priority": "high"}'

# Terminal 2: Should receive task.created event
# {"type":"task_update","event":{"event_type":"task.created",...}}

# Terminal 3: Update the task
curl -X PATCH http://localhost:8000/api/tasks/TASK_ID \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"title": "Updated Title"}'

# Terminal 2: Should receive task.updated event

# Terminal 3: Complete the task
curl -X PATCH http://localhost:8000/api/tasks/TASK_ID/complete \
  -H "Authorization: Bearer $TOKEN"

# Terminal 2: Should receive task.completed event
```

### Test Recurring Task Service Invocation

```bash
# Create a recurring task
curl -X POST http://localhost:8000/api/tasks \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "title": "Daily Standup",
    "description": "Team standup meeting",
    "due_date": "2026-02-08T10:00:00Z",
    "recurrence_pattern": {
      "frequency": "daily",
      "interval": 1
    }
  }'

# Complete the recurring task
curl -X PATCH http://localhost:8000/api/tasks/TASK_ID/complete \
  -H "Authorization: Bearer $TOKEN"

# Watch recurring task service logs
kubectl logs -l app=recurring-task-service -c recurring-task-service --tail=50

# Should see:
# "🔄 Processing task.completed for task <task-id>"
# "Fetching task <task-id> from backend via Dapr"
# "🔄 Creating next recurring task for user <user-id>"
# "✅ Next recurring task created: <new-task-id>"

# Verify new task was created
curl -X GET http://localhost:8000/api/tasks \
  -H "Authorization: Bearer $TOKEN"
```

---

## Next Steps After Deployment

1. **Verify Deployment**
   ```powershell
   # Run comprehensive tests
   # See TESTING_GUIDE.md for detailed instructions
   kubectl get pods
   kubectl get components
   ```

2. **Integrate Backend**
   ```powershell
   # Follow backend-integration/INTEGRATION_GUIDE.md
   # - Copy dapr_publisher.py to backend
   # - Initialize publisher in main.py
   # - Add event publishing to task operations
   ```

3. **Integrate Frontend**
   ```powershell
   # Follow frontend-integration/FRONTEND_GUIDE.md
   # - Copy websocket-client.ts to frontend/lib/
   # - Add NEXT_PUBLIC_WS_URL environment variable
   # - Use useWebSocket hook in components
   ```

4. **Test Real-Time Updates**
   ```powershell
   # Connect WebSocket and create tasks
   # See "Real-Time Testing Workflow" above
   ```

5. **Monitor Services**
   - Check logs regularly: `kubectl logs -l app=<service-name> -f`
   - Monitor pod health: `kubectl get pods -w`
   - Review audit logs: `curl http://localhost:8003/audit-logs`

6. **Production Readiness**
   - Add monitoring (Prometheus + Grafana)
   - Add tracing (Jaeger)
   - Configure resource limits and autoscaling
   - Set up alerting (AlertManager)
   - Use WSS (secure WebSocket) in production
   - Add JWT authentication to WebSocket service
