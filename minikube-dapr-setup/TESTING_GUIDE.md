# Phase 5 Complete Testing Guide

This guide provides step-by-step instructions to test all Phase 5 features including real-time WebSocket updates, Dapr integration, and service-to-service communication.

## Prerequisites

Ensure Phase 5 is deployed:
```powershell
.\deploy-phase5-complete.ps1
```

## Test 1: Infrastructure Health Check

### Verify all pods are running

```bash
kubectl get pods
```

Expected output - all pods should show `2/2` (app + Dapr sidecar):
```
NAME                                    READY   STATUS    RESTARTS   AGE
backend-xxx                             2/2     Running   0          5m
websocket-service-xxx                   2/2     Running   0          5m
recurring-task-service-xxx              2/2     Running   0          5m
notification-service-xxx                2/2     Running   0          5m
audit-log-service-xxx                   2/2     Running   0          5m
kafka-xxx                               1/1     Running   0          5m
postgres-xxx                            1/1     Running   0          5m
```

### Verify Dapr components

```bash
kubectl get components
```

Expected output:
```
NAME                AGE
kafka-pubsub        5m
statestore          5m
secrets             5m
cron-binding        5m
```

### Check Dapr subscriptions

```bash
# Backend subscriptions
kubectl exec -it deploy/backend -c daprd -- curl http://localhost:3500/v1.0/metadata | jq '.subscriptions'

# WebSocket service subscriptions
kubectl exec -it deploy/websocket-service -c daprd -- curl http://localhost:3500/v1.0/metadata | jq '.subscriptions'
```

## Test 2: Backend Event Publishing

### Setup port forwarding

```bash
# Terminal 1 - Backend
kubectl port-forward svc/backend 8000:8000

# Terminal 2 - WebSocket service
kubectl port-forward svc/websocket-service 8004:8004
```

### Get authentication token

```bash
# Register a test user
curl -X POST http://localhost:8000/api/auth/register \
  -H "Content-Type: application/json" \
  -d '{
    "email": "test@example.com",
    "password": "testpass123",
    "name": "Test User"
  }'

# Login to get token
curl -X POST http://localhost:8000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "test@example.com",
    "password": "testpass123"
  }'

# Save the token
export TOKEN="<your-jwt-token>"
export USER_ID="<your-user-id>"
```

### Test task creation with event publishing

```bash
# Create a task
curl -X POST http://localhost:8000/api/tasks \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "title": "Test Task with Events",
    "description": "Testing event publishing",
    "priority": "high"
  }'
```

### Verify events were published

```bash
# Check backend logs for event publishing
kubectl logs -l app=backend -c backend --tail=50 | grep -i "publish"

# Should see:
# "Published task.created event to task-events"
# "Published task.created event to task-updates"

# Check Dapr sidecar logs
kubectl logs -l app=backend -c daprd --tail=50 | grep -i "publish"
```

## Test 3: WebSocket Real-Time Updates

### Connect WebSocket client

Using `wscat` (install: `npm install -g wscat`):

```bash
# Connect to WebSocket service
wscat -c "ws://localhost:8004/ws?user_id=$USER_ID&token=$TOKEN"

# You should see:
# Connected
# < {"type":"connected","message":"WebSocket connected successfully",...}
```

### Test real-time task updates

Keep the WebSocket connection open, then in another terminal:

```bash
# Create a task
curl -X POST http://localhost:8000/api/tasks \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"title": "Real-time Test Task"}'

# Update a task
curl -X PATCH http://localhost:8000/api/tasks/<task-id> \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"title": "Updated Title"}'

# Complete a task
curl -X PATCH http://localhost:8000/api/tasks/<task-id>/complete \
  -H "Authorization: Bearer $TOKEN"

# Delete a task
curl -X DELETE http://localhost:8000/api/tasks/<task-id> \
  -H "Authorization: Bearer $TOKEN"
```

**Expected WebSocket messages:**

```json
// Task created
{"type":"task_update","event":{"event_type":"task.created","user_id":"...","task_id":"...","title":"Real-time Test Task"}}

// Task updated
{"type":"task_update","event":{"event_type":"task.updated","user_id":"...","task_id":"...","updated_fields":{"title":"Updated Title"}}}

// Task completed
{"type":"task_update","event":{"event_type":"task.completed","user_id":"...","task_id":"..."}}

// Task deleted
{"type":"task_update","event":{"event_type":"task.deleted","user_id":"...","task_id":"..."}}
```

### Check WebSocket service logs

```bash
kubectl logs -l app=websocket-service -c websocket-service -f

# Should see:
# "New WebSocket connection from user: <user-id>"
# "📡 Received task update event: task.created"
# "Broadcasting to 1 connections for user <user-id>"
```

## Test 4: Service Invocation (Recurring Tasks)

### Create a recurring task

```bash
curl -X POST http://localhost:8000/api/tasks \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "title": "Daily Standup",
    "description": "Team standup meeting",
    "priority": "high",
    "due_date": "2026-02-08T10:00:00Z",
    "recurrence_pattern": {
      "frequency": "daily",
      "interval": 1
    }
  }'

# Save the task ID
export RECURRING_TASK_ID="<task-id>"
```

### Complete the recurring task

```bash
curl -X PATCH http://localhost:8000/api/tasks/$RECURRING_TASK_ID/complete \
  -H "Authorization: Bearer $TOKEN"
```

### Verify next task was created via service invocation

```bash
# Check recurring task service logs
kubectl logs -l app=recurring-task-service -c recurring-task-service --tail=50

# Should see:
# "🔄 Processing task.completed for task <task-id>"
# "Fetching task <task-id> from backend via Dapr"
# "🔄 Creating next recurring task for user <user-id>"
# "✅ Next recurring task created: <new-task-id>"

# List tasks to verify new task was created
curl -X GET http://localhost:8000/api/tasks \
  -H "Authorization: Bearer $TOKEN"

# Should see a new task with title "Daily Standup" and due_date = tomorrow
```

### Verify Dapr service invocation

```bash
# Check Dapr sidecar logs for service invocation
kubectl logs -l app=recurring-task-service -c daprd --tail=50 | grep -i "invoke"

# Should see:
# "Invoked app backend with method POST /api/tasks"
```

## Test 5: State Store Integration

### Test state store caching

```bash
# The recurring task service caches task details in state store
# Check state store logs
kubectl logs -l app=recurring-task-service -c recurring-task-service --tail=50 | grep -i "state"

# Should see:
# "Task <task-id> found in state store"
# "Saved to state store: task-<task-id>"
```

### Verify state in Postgres

```bash
# Port forward Postgres
kubectl port-forward svc/postgres 5432:5432

# Connect to Postgres
psql -h localhost -U postgres -d dapr_state

# Query state
SELECT key, value FROM state WHERE key LIKE 'task-%';
```

## Test 6: Notification Service

### Verify notification service receives events

```bash
kubectl logs -l app=notification-service -c notification-service -f

# Create a task and watch for notification
curl -X POST http://localhost:8000/api/tasks \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"title": "Notification Test"}'

# Should see in logs:
# "📧 Sending notification: Task created - Notification Test"
```

## Test 7: Audit Log Service

### Verify audit logs are created

```bash
kubectl logs -l app=audit-log-service -c audit-log-service -f

# Perform various operations
curl -X POST http://localhost:8000/api/tasks \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"title": "Audit Test"}'

# Should see in logs:
# "📝 Audit log: task.created by user <user-id>"
```

## Test 8: Cron Binding (Scheduled Tasks)

### Verify cron binding is working

```bash
# Check recurring task service logs for cron triggers
kubectl logs -l app=recurring-task-service -c recurring-task-service -f

# Should see periodic messages:
# "⏰ Cron triggered - checking for recurring tasks"
```

### Test cron endpoint manually

```bash
kubectl port-forward svc/recurring-task-service 8002:8002

curl -X POST http://localhost:8002/cron

# Should return:
# {"status": "SUCCESS"}
```

## Test 9: Secrets Management

### Verify secrets are loaded

```bash
# Check backend logs for secret loading
kubectl logs -l app=backend -c backend --tail=50 | grep -i "secret"

# Should see:
# "Loaded JWT secret from Dapr secrets"
```

### Test secret retrieval via Dapr

```bash
kubectl exec -it deploy/backend -c backend -- curl http://localhost:3500/v1.0/secrets/kubernetes/jwt-secret

# Should return the secret value
```

## Test 10: End-to-End Flow

### Complete end-to-end test

1. **Connect WebSocket client**
   ```bash
   wscat -c "ws://localhost:8004/ws?user_id=$USER_ID&token=$TOKEN"
   ```

2. **Create a recurring task**
   ```bash
   curl -X POST http://localhost:8000/api/tasks \
     -H "Authorization: Bearer $TOKEN" \
     -H "Content-Type: application/json" \
     -d '{
       "title": "Weekly Report",
       "due_date": "2026-02-08T17:00:00Z",
       "recurrence_pattern": {"frequency": "weekly", "interval": 1}
     }'
   ```

3. **Verify WebSocket receives task.created event**
   - Check WebSocket client for message

4. **Complete the task**
   ```bash
   curl -X PATCH http://localhost:8000/api/tasks/<task-id>/complete \
     -H "Authorization: Bearer $TOKEN"
   ```

5. **Verify WebSocket receives task.completed event**
   - Check WebSocket client for message

6. **Verify next recurring task was created**
   ```bash
   curl -X GET http://localhost:8000/api/tasks \
     -H "Authorization: Bearer $TOKEN"
   ```

7. **Verify WebSocket receives task.created event for new task**
   - Check WebSocket client for message

8. **Check all service logs**
   ```bash
   # Backend published events
   kubectl logs -l app=backend -c backend --tail=20

   # WebSocket service broadcasted updates
   kubectl logs -l app=websocket-service -c websocket-service --tail=20

   # Recurring task service created next task
   kubectl logs -l app=recurring-task-service -c recurring-task-service --tail=20

   # Notification service sent notifications
   kubectl logs -l app=notification-service -c notification-service --tail=20

   # Audit log service logged actions
   kubectl logs -l app=audit-log-service -c audit-log-service --tail=20
   ```

## Troubleshooting

### WebSocket connection fails

**Check service is running:**
```bash
kubectl get pods -l app=websocket-service
kubectl logs -l app=websocket-service -c websocket-service
```

**Check Dapr sidecar:**
```bash
kubectl logs -l app=websocket-service -c daprd
```

**Check port forwarding:**
```bash
kubectl port-forward svc/websocket-service 8004:8004
curl http://localhost:8004/health
```

### Events not being received

**Check Kafka is running:**
```bash
kubectl get pods -l app=kafka
kubectl logs -l app=kafka
```

**Check Dapr pub/sub component:**
```bash
kubectl get component kafka-pubsub -o yaml
```

**Check service scopes:**
```bash
kubectl get component kafka-pubsub -o yaml | grep -A 10 scopes
```

**Check backend is publishing:**
```bash
kubectl logs -l app=backend -c backend | grep -i "publish"
```

### Service invocation fails

**Check both services have Dapr sidecars:**
```bash
kubectl get pods
# Should show 2/2 for both services
```

**Check app-id annotations:**
```bash
kubectl get deployment backend -o yaml | grep app-id
kubectl get deployment recurring-task-service -o yaml | grep app-id
```

**Check Dapr logs:**
```bash
kubectl logs -l app=recurring-task-service -c daprd | grep -i "invoke"
```

### State store not working

**Check Postgres is running:**
```bash
kubectl get pods -l app=postgres
```

**Check state store component:**
```bash
kubectl get component statestore -o yaml
```

**Test state store directly:**
```bash
kubectl exec -it deploy/backend -c backend -- curl -X POST http://localhost:3500/v1.0/state/statestore \
  -H "Content-Type: application/json" \
  -d '[{"key":"test","value":"hello"}]'

kubectl exec -it deploy/backend -c backend -- curl http://localhost:3500/v1.0/state/statestore/test
```

## Performance Testing

### Load test WebSocket connections

```bash
# Install artillery
npm install -g artillery

# Create load test config
cat > websocket-load-test.yml <<EOF
config:
  target: "ws://localhost:8004"
  phases:
    - duration: 60
      arrivalRate: 10
scenarios:
  - engine: ws
    flow:
      - connect:
          url: "/ws?user_id=load-test-{{ \$randomNumber() }}"
      - think: 30
EOF

# Run load test
artillery run websocket-load-test.yml
```

### Monitor resource usage

```bash
# Watch pod resource usage
kubectl top pods

# Watch node resource usage
kubectl top nodes
```

## Summary

After completing all tests, you should have verified:

- ✅ All services are running with Dapr sidecars
- ✅ Backend publishes events to Kafka via Dapr
- ✅ WebSocket service receives events and broadcasts to clients
- ✅ Real-time updates work in WebSocket clients
- ✅ Service invocation works between services
- ✅ State store caches data correctly
- ✅ Notification service processes events
- ✅ Audit log service logs all actions
- ✅ Cron binding triggers scheduled tasks
- ✅ Secrets are loaded from Kubernetes
- ✅ End-to-end flow works correctly

**Next Steps:**
1. Integrate frontend WebSocket client (see `frontend-integration/FRONTEND_GUIDE.md`)
2. Update backend to use DaprEventPublisher (see `backend-integration/INTEGRATION_GUIDE.md`)
3. Deploy to production environment
