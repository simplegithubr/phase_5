# Phase 5: Kafka Consumer Microservices

## Overview

Phase 5 adds **event-driven consumer microservices** on top of Phase 4. These services consume task lifecycle events from Kafka and perform specific actions.

**Important**: Phase 5 does NOT modify Phase 4 code. It only adds new services that listen to events.

## Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                         Phase 4 (Existing)                       │
│  ┌──────────┐         ┌────────────┐        ┌──────────────┐   │
│  │ Frontend │────────▶│  Backend   │───────▶│  PostgreSQL  │   │
│  │ (Next.js)│         │  (FastAPI) │        │   Database   │   │
│  └──────────┘         └────────────┘        └──────────────┘   │
│                              │                                   │
│                              │ Publishes Events                  │
│                              ▼                                   │
│                       ┌─────────────┐                           │
│                       │    Kafka    │                           │
│                       │ (Redpanda)  │                           │
│                       └─────────────┘                           │
└──────────────────────────────┬──────────────────────────────────┘
                               │
                               │ Events Flow
                               ▼
┌─────────────────────────────────────────────────────────────────┐
│                    Phase 5 (New - Consumers)                     │
│                                                                   │
│  ┌──────────────────────┐  ┌──────────────────────┐            │
│  │ Notification Service │  │ Recurring Task Svc   │            │
│  │   (Port 8001)        │  │   (Port 8002)        │            │
│  │                      │  │                      │            │
│  │ • Task created       │  │ • Creates next task  │            │
│  │ • Task updated       │  │   when recurring     │            │
│  │ • Task completed     │  │   task is completed  │            │
│  │ • Reminders          │  │                      │            │
│  └──────────────────────┘  └──────────────────────┘            │
│                                                                   │
│  ┌──────────────────────┐                                       │
│  │ Audit Log Service    │                                       │
│  │   (Port 8003)        │                                       │
│  │                      │                                       │
│  │ • Logs ALL events    │                                       │
│  │ • Compliance/History │                                       │
│  │ • Query API          │                                       │
│  └──────────────────────┘                                       │
└─────────────────────────────────────────────────────────────────┘
```

## Services

### 1. Notification Service (Port 8001)
**Purpose**: Send notifications when tasks are created, updated, or due.

**Consumes**:
- `task.created` - Notify user of new task
- `task.updated` - Notify user of task changes
- `task.completed` - Congratulate user on completion
- `reminder.triggered` - Send reminder notifications

**Current Implementation**: Logs to console (ready for email/SMS/push integration)

**Endpoints**:
- `GET /health` - Health check
- `GET /dapr/subscribe` - Dapr subscription configuration
- `POST /events/task` - Event handler (called by Dapr)

### 2. Recurring Task Service (Port 8002)
**Purpose**: Automatically create the next task when a recurring task is completed.

**Consumes**:
- `task.completed` - Check if task has recurrence pattern and create next task

**Logic**:
1. Receives `task.completed` event
2. Fetches task details from Phase 4 backend
3. If task has `recurrence_pattern`, calculates next due date
4. Creates new task via Phase 4 API

**Supported Frequencies**: daily, weekly, monthly, yearly

**Endpoints**:
- `GET /health` - Health check
- `GET /dapr/subscribe` - Dapr subscription configuration
- `POST /events/task-completed` - Event handler

### 3. Audit Log Service (Port 8003)
**Purpose**: Log ALL task events for compliance, history, and analytics.

**Consumes**: ALL events from `task-events` topic

**Storage**:
- In-memory (for demo)
- File-based (`/tmp/audit_logs.jsonl`)
- Ready for database integration (PostgreSQL, MongoDB, etc.)

**Endpoints**:
- `GET /health` - Health check
- `GET /dapr/subscribe` - Dapr subscription configuration
- `POST /events/audit` - Event handler
- `GET /audit-logs?user_id={id}&limit={n}` - Query audit logs
- `GET /audit-logs/stats` - Get statistics

## Technology Stack

- **Language**: Python 3.11
- **Framework**: FastAPI
- **Message Broker**: Kafka (Redpanda)
- **Service Mesh**: Dapr (pub/sub)
- **Container**: Docker
- **Orchestration**: Kubernetes
- **Deployment**: Helm (optional)

## Deployment

### Prerequisites

1. Phase 4 must be running
2. Kafka/Redpanda must be running
3. Dapr must be installed in Kubernetes cluster

### Option 1: Docker Compose (Local Testing)

```bash
# Build images
./build_phase5_images.sh  # or build_phase5_images.bat on Windows

# Start services
docker-compose -f docker-compose.phase5.yml up -d

# View logs
docker-compose -f docker-compose.phase5.yml logs -f
```

### Option 2: Kubernetes Deployment

```bash
# Build images
./build_phase5_images.sh

# Load images into Minikube (if using Minikube)
minikube image load notification-service:latest
minikube image load recurring-task-service:latest
minikube image load audit-log-service:latest

# Deploy to Kubernetes
./deploy_phase5_k8s.sh

# Check status
kubectl get pods | grep -E "notification|recurring|audit"

# View logs
kubectl logs -l app=notification-service -c notification-service -f
kubectl logs -l app=recurring-task-service -c recurring-task-service -f
kubectl logs -l app=audit-log-service -c audit-log-service -f
```

## Testing

### 1. Test Notification Service

```bash
# Create a task in Phase 4 (via frontend or API)
# Check notification service logs
kubectl logs -l app=notification-service -c notification-service

# You should see:
# 📧 NOTIFICATION: User {user_id} - New task created: '{title}' (ID: {task_id})
```

### 2. Test Recurring Task Service

```bash
# Create a task with recurrence_pattern
# Complete the task
# Check recurring task service logs
kubectl logs -l app=recurring-task-service -c recurring-task-service

# You should see:
# 🔄 Creating next recurring task for user {user_id}: {title}
```

### 3. Test Audit Log Service

```bash
# Perform any task operation (create, update, complete, delete)
# Check audit logs
kubectl port-forward svc/audit-log-service 8003:8003

# Query audit logs
curl http://localhost:8003/audit-logs

# Get statistics
curl http://localhost:8003/audit-logs/stats
```

## Event Flow Example

1. **User creates a task** (Phase 4 Frontend → Backend)
2. **Backend publishes event** to Kafka topic `task-events`
3. **Dapr delivers event** to all subscribed services:
   - Notification Service → Logs "Task created" notification
   - Audit Log Service → Stores event in audit log

4. **User completes the task** (Phase 4 Frontend → Backend)
5. **Backend publishes event** to Kafka
6. **Dapr delivers event**:
   - Notification Service → Logs "Task completed" notification
   - Recurring Task Service → Creates next task (if recurring)
   - Audit Log Service → Stores event

## Configuration

### Environment Variables

**Notification Service**:
- `LOG_LEVEL` - Logging level (default: INFO)

**Recurring Task Service**:
- `LOG_LEVEL` - Logging level (default: INFO)
- `BACKEND_API_URL` - Phase 4 backend URL (default: http://backend:8000)

**Audit Log Service**:
- `LOG_LEVEL` - Logging level (default: INFO)

### Dapr Configuration

File: `dapr/components/pubsub.yaml`

```yaml
scopes:
- backend                    # Phase 4 (publisher)
- notification-service       # Phase 5 (consumer)
- recurring-task-service     # Phase 5 (consumer)
- audit-log-service          # Phase 5 (consumer)
```

## Troubleshooting

### Services not receiving events

1. Check Dapr sidecar is running:
   ```bash
   kubectl get pods -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.spec.containers[*].name}{"\n"}{end}'
   ```
   You should see `daprd` container alongside your app container.

2. Check Dapr pub/sub component:
   ```bash
   kubectl get component kafka-pubsub
   ```

3. Check Kafka is running:
   ```bash
   kubectl get pods | grep kafka
   ```

### Events not being published

1. Check Phase 4 backend logs:
   ```bash
   kubectl logs -l app=backend -c backend
   ```

2. Verify Kafka topic exists:
   ```bash
   # If using Redpanda
   kubectl exec -it <kafka-pod> -- rpk topic list
   ```

### Service crashes or restarts

1. Check pod status:
   ```bash
   kubectl describe pod <pod-name>
   ```

2. Check logs:
   ```bash
   kubectl logs <pod-name> -c <container-name>
   ```

## Future Enhancements

1. **Notification Service**:
   - Integrate with SendGrid/Twilio for email/SMS
   - Add push notifications
   - Support notification preferences per user

2. **Recurring Task Service**:
   - Support complex recurrence patterns (e.g., "every 2nd Tuesday")
   - Handle timezone conversions
   - Add recurrence end dates

3. **Audit Log Service**:
   - Persist to PostgreSQL/MongoDB
   - Add search and filtering
   - Export audit logs to CSV/JSON
   - Add retention policies

## Summary

Phase 5 adds **3 independent consumer microservices** that process task events:
- ✅ Does NOT modify Phase 4 code
- ✅ Uses Dapr pub/sub for loose coupling
- ✅ Each service is independently scalable
- ✅ Ready for production with minor enhancements

**Next Steps**: Deploy and test each service, then integrate with real notification providers.
