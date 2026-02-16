# Backend Integration Guide

## Overview

This integration adds Dapr event publishing to your existing FastAPI backend, enabling Phase 5 services to receive task lifecycle events.

## Files to Add

### 1. Add to Backend: `backend/src/events/dapr_publisher.py`

Copy the `dapr_publisher.py` file to your backend's `src/events/` directory.

**What it does:**
- Publishes events to Kafka via Dapr HTTP API
- Publishes to both `task-events` (for Phase 5 services) and `task-updates` (for WebSocket)
- Handles all task lifecycle events (created, updated, completed, deleted)

### 2. Modify: `backend/src/services/task_service.py`

Add event publishing to your task service methods:

```python
from ..events.dapr_publisher import dapr_publisher

class TaskService:
    async def create_task(self, session: AsyncSession, task_data: TaskCreate, user_id: str) -> TaskRead:
        # Existing code to create task
        task = Task(**task_data.model_dump(), user_id=user_id)
        created_task = await self.repository.create(session, task)

        # NEW: Publish event
        try:
            task_dict = {
                "id": created_task.id,
                "title": created_task.title,
                "description": created_task.description,
                "priority": created_task.priority,
                "due_date": created_task.due_date.isoformat() if created_task.due_date else None,
                "tags": created_task.tags or []
            }
            await dapr_publisher.publish_task_created(user_id, task_dict)
        except Exception as e:
            logger.error(f"Failed to publish task.created event: {str(e)}")

        return TaskRead.model_validate(created_task)

    async def update_task(self, session: AsyncSession, task_id: int, task_data: TaskUpdate, user_id: str) -> TaskRead:
        # Existing code to update task
        updated_task = await self.repository.update(session, task_id, ...)

        # NEW: Publish event
        try:
            updated_fields = {}
            if task_data.title is not None:
                updated_fields["title"] = task_data.title
            if task_data.priority is not None:
                updated_fields["priority"] = task_data.priority

            await dapr_publisher.publish_task_updated(user_id, task_id, updated_fields)
        except Exception as e:
            logger.error(f"Failed to publish task.updated event: {str(e)}")

        return TaskRead.model_validate(updated_task)

    async def toggle_task_complete(self, session: AsyncSession, task_id: int, user_id: str) -> TaskRead:
        # Existing code to toggle completion
        updated_task = await self.repository.toggle_complete(session, task_id, user_id)

        # NEW: Publish event if task was completed
        try:
            if updated_task.is_complete:
                await dapr_publisher.publish_task_completed(user_id, task_id)
        except Exception as e:
            logger.error(f"Failed to publish task.completed event: {str(e)}")

        return TaskRead.model_validate(updated_task)

    async def delete_task(self, session: AsyncSession, task_id: int, user_id: str) -> None:
        # Existing code to delete task
        await self.repository.delete(session, task_id, user_id)

        # NEW: Publish event
        try:
            await dapr_publisher.publish_task_deleted(user_id, task_id)
        except Exception as e:
            logger.error(f"Failed to publish task.deleted event: {str(e)}")
```

### 3. Modify: `backend/src/main.py`

Add Dapr publisher lifecycle management:

```python
from .events.dapr_publisher import dapr_publisher

app = FastAPI(title="Todo API")

@app.on_event("startup")
async def startup_event():
    """Initialize Dapr publisher on startup"""
    logger.info("Starting up - Dapr publisher ready")

@app.on_event("shutdown")
async def shutdown_event():
    """Close Dapr publisher on shutdown"""
    await dapr_publisher.close()
    logger.info("Shutting down - Dapr publisher closed")
```

### 4. Add Dependency: `backend/requirements.txt`

Add httpx if not already present:

```
httpx>=0.26.0
```

## Deployment Changes

### Update Dapr Component

Modify `dapr-components/pubsub-kafka.yaml` to include backend scope:

```yaml
scopes:
- backend  # ADD THIS
- notification-service
- recurring-task-service
- audit-log-service
- websocket-service
```

### Update Backend Deployment

Modify `backend` Kubernetes deployment to add Dapr annotations:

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
        dapr.io/app-id: "backend"
        dapr.io/app-port: "8000"
        dapr.io/log-level: "info"
```

## Testing

### 1. Verify Dapr Sidecar

```bash
kubectl get pods -l app=backend
# Should show 2/2 containers (backend + daprd)
```

### 2. Test Event Publishing

```bash
# Create a task via API
curl -X POST http://localhost:8000/api/tasks \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"title": "Test Task", "priority": "high"}'

# Check notification service logs
kubectl logs -l app=notification-service -c notification-service --tail=20
# Should see: "📧 NOTIFICATION: New task created"

# Check audit log service logs
kubectl logs -l app=audit-log-service -c audit-log-service --tail=20
# Should see: "📝 AUDIT LOG: TASK_CREATED"
```

### 3. Verify Event Flow

```bash
# Watch logs in real-time
kubectl logs -l app=notification-service -c notification-service -f

# In another terminal, create/update/complete tasks
# You should see events appearing in the logs
```

## Troubleshooting

### Events not being published

**Check Dapr sidecar logs:**
```bash
kubectl logs -l app=backend -c daprd --tail=50
```

**Check backend logs:**
```bash
kubectl logs -l app=backend -c backend --tail=50 | grep "publish"
```

### Dapr sidecar not injecting

**Verify Dapr is installed:**
```bash
kubectl get pods -n dapr-system
```

**Check deployment annotations:**
```bash
kubectl get deployment backend -o yaml | grep dapr
```

## Summary

After this integration:
- ✅ Backend publishes events to Kafka via Dapr
- ✅ Phase 5 services receive events automatically
- ✅ Real-time updates flow to WebSocket service
- ✅ No direct Kafka dependencies in backend code
- ✅ Events published to both `task-events` and `task-updates` topics
