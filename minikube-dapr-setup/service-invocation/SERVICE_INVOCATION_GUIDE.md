# Service Invocation Guide

## Overview

Dapr Service Invocation allows services to call each other without knowing their exact location. This is critical for the recurring task service to create new tasks via the backend API.

## Architecture

```
Recurring Task Service → Dapr Sidecar → Backend Dapr Sidecar → Backend API
```

**Benefits:**
- Service discovery (no hardcoded URLs)
- Automatic retries
- Distributed tracing
- mTLS encryption

## Implementation

### Update Recurring Task Service

Replace the HTTP call to backend with Dapr service invocation:

**Before (Direct HTTP):**
```python
# ❌ Direct HTTP call - requires knowing backend URL
response = requests.post(
    "http://backend:8000/api/tasks",
    json=task_data,
    headers={"Authorization": f"Bearer {token}"}
)
```

**After (Dapr Service Invocation):**
```python
# ✅ Dapr service invocation - automatic service discovery
response = requests.post(
    f"http://localhost:{DAPR_HTTP_PORT}/v1.0/invoke/backend/method/api/tasks",
    json=task_data,
    headers={"Authorization": f"Bearer {token}"}
)
```

### Complete Updated Code

See `recurring-task-service-updated.py` for the complete implementation with:
- Dapr service invocation to create tasks
- State store integration to cache task details
- Improved error handling
- Retry logic

## Configuration

### 1. Backend Deployment

Ensure backend has Dapr annotations:

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: backend
spec:
  template:
    metadata:
      annotations:
        dapr.io/enabled: "true"
        dapr.io/app-id: "backend"  # This is the service ID
        dapr.io/app-port: "8000"
```

### 2. Recurring Task Service Deployment

Already configured with Dapr annotations:

```yaml
annotations:
  dapr.io/enabled: "true"
  dapr.io/app-id: "recurring-task-service"
  dapr.io/app-port: "8002"
```

## Testing

### 1. Test Service Invocation

```bash
# Port forward recurring task service
kubectl port-forward svc/recurring-task-service 8002:8002

# Test calling backend via Dapr
curl -X POST http://localhost:3500/v1.0/invoke/backend/method/api/tasks \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $TOKEN" \
  -d '{"title": "Test Task via Dapr"}'
```

### 2. Test End-to-End

1. Create a recurring task with recurrence pattern
2. Complete the task
3. Check recurring task service logs
4. Verify new task was created

```bash
# Watch logs
kubectl logs -l app=recurring-task-service -c recurring-task-service -f

# Complete a recurring task
curl -X PATCH http://localhost:8000/api/tasks/123/complete \
  -H "Authorization: Bearer $TOKEN"

# Should see in logs:
# "🔄 Creating next recurring task..."
# "✅ Next task created via Dapr service invocation"
```

## Troubleshooting

### Service invocation fails

**Check both services have Dapr sidecars:**
```bash
kubectl get pods
# Should show 2/2 containers for both backend and recurring-task-service
```

**Check Dapr logs:**
```bash
kubectl logs -l app=recurring-task-service -c daprd
kubectl logs -l app=backend -c daprd
```

**Verify app-id:**
```bash
kubectl get deployment backend -o yaml | grep app-id
kubectl get deployment recurring-task-service -o yaml | grep app-id
```

### Authentication fails

The service needs a valid JWT token to call backend API. Options:

1. **Service-to-service token** (recommended):
   - Create a service account token
   - Store in Kubernetes secret
   - Inject into recurring task service

2. **Skip auth for internal calls**:
   - Add internal API endpoints that don't require auth
   - Only accessible via Dapr service invocation

## State Store Integration

The recurring task service can also use Dapr state store to cache task details:

```python
# Save task details to state store
state_url = f"http://localhost:{DAPR_HTTP_PORT}/v1.0/state/{STATE_STORE_NAME}"
state_data = [{
    "key": f"task-{task_id}",
    "value": task_details
}]
requests.post(state_url, json=state_data)

# Retrieve task details from state store
state_url = f"http://localhost:{DAPR_HTTP_PORT}/v1.0/state/{STATE_STORE_NAME}/task-{task_id}"
response = requests.get(state_url)
task_details = response.json()
```

## Summary

With Dapr service invocation:
- ✅ No hardcoded service URLs
- ✅ Automatic service discovery
- ✅ Built-in retries and timeouts
- ✅ Distributed tracing
- ✅ mTLS encryption
- ✅ Works across namespaces and clusters
