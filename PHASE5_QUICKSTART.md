# Phase 5 Quick Start Guide

## 🚀 Quick Start (5 Minutes)

### Step 1: Build the Services (2 min)

```bash
# On Linux/Mac
chmod +x build_phase5_images.sh
./build_phase5_images.sh

# On Windows
build_phase5_images.bat
```

**Expected Output**:
```
✅ All Phase 5 services built successfully!

Images created:
  - notification-service:latest
  - recurring-task-service:latest
  - audit-log-service:latest
```

### Step 2: Start Services with Docker Compose (1 min)

```bash
# Create network if it doesn't exist
docker network create todo-network

# Start Phase 5 services
docker-compose -f docker-compose.phase5.yml up -d
```

**Verify Services Are Running**:
```bash
docker ps | grep -E "notification|recurring|audit"
```

You should see 3 containers running.

### Step 3: Test the Services (2 min)

**Test 1: Health Checks**
```bash
# Notification Service
curl http://localhost:8001/health

# Recurring Task Service
curl http://localhost:8002/health

# Audit Log Service
curl http://localhost:8003/health
```

**Expected Response** (for each):
```json
{"status": "healthy", "service": "notification-service"}
```

**Test 2: Check Dapr Subscriptions**
```bash
# Notification Service
curl http://localhost:8001/dapr/subscribe

# Recurring Task Service
curl http://localhost:8002/dapr/subscribe

# Audit Log Service
curl http://localhost:8003/dapr/subscribe
```

**Expected Response**: JSON array with subscription configuration

**Test 3: View Logs**
```bash
# Watch all Phase 5 services
docker-compose -f docker-compose.phase5.yml logs -f

# Or individual services
docker logs notification-service -f
docker logs recurring-task-service -f
docker logs audit-log-service -f
```

### Step 4: Trigger Events (Test End-to-End)

**Option A: Use Phase 4 Frontend**
1. Open Phase 4 frontend (http://localhost:3000)
2. Create a new task
3. Watch the logs - you should see:
   - Notification service logs: "📧 NOTIFICATION: User X - New task created"
   - Audit log service logs: "📝 AUDIT LOG: TASK_CREATED"

**Option B: Use API Directly**
```bash
# Get auth token first (replace with your credentials)
TOKEN="your-jwt-token"

# Create a task
curl -X POST http://localhost:8000/api/tasks \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "title": "Test Task from Phase 5",
    "description": "Testing event flow",
    "priority": "high"
  }'

# Check logs immediately
docker logs notification-service --tail 20
docker logs audit-log-service --tail 20
```

### Step 5: Query Audit Logs

```bash
# Get all audit logs
curl http://localhost:8003/audit-logs

# Get statistics
curl http://localhost:8003/audit-logs/stats
```

**Expected Response**:
```json
{
  "total_events": 5,
  "events_by_type": {
    "task.created": 3,
    "task.updated": 1,
    "task.completed": 1
  },
  "unique_users": 2
}
```

## 🔧 Troubleshooting

### Services won't start
```bash
# Check if ports are already in use
netstat -an | grep -E "8001|8002|8003"

# Check Docker logs
docker-compose -f docker-compose.phase5.yml logs
```

### Not receiving events
1. **Check Kafka is running**:
   ```bash
   docker ps | grep kafka
   ```

2. **Check Phase 4 backend is publishing events**:
   ```bash
   docker logs backend | grep "publish"
   ```

3. **Verify Dapr is configured** (if using Kubernetes):
   ```bash
   kubectl get component kafka-pubsub
   ```

### Services crash on startup
```bash
# Check detailed logs
docker logs notification-service
docker logs recurring-task-service
docker logs audit-log-service

# Common issues:
# - Missing dependencies: Rebuild images
# - Port conflicts: Change ports in docker-compose.phase5.yml
# - Network issues: Ensure todo-network exists
```

## 📊 Verification Checklist

- [ ] All 3 Docker images built successfully
- [ ] All 3 containers are running (`docker ps`)
- [ ] Health checks return 200 OK
- [ ] Dapr subscriptions are configured
- [ ] Creating a task triggers notification service
- [ ] Creating a task triggers audit log service
- [ ] Audit logs can be queried via API
- [ ] No errors in service logs

## 🎯 Success Criteria

You know Phase 5 is working when:

1. **Notification Service**: Logs appear when you create/update/complete tasks
2. **Recurring Task Service**: Ready to create next task (needs recurring task feature in Phase 4)
3. **Audit Log Service**: All events are logged and queryable via API

## 🚀 Deploy to Kubernetes

Once local testing works:

```bash
# Build and load images
./build_phase5_images.sh
minikube image load notification-service:latest
minikube image load recurring-task-service:latest
minikube image load audit-log-service:latest

# Deploy
./deploy_phase5_k8s.sh

# Verify
kubectl get pods | grep -E "notification|recurring|audit"
```

## 📝 Next Steps

1. ✅ Phase 5 services are running
2. ⏭️ Integrate real notification providers (SendGrid, Twilio)
3. ⏭️ Add recurring task feature to Phase 4 backend
4. ⏭️ Persist audit logs to database
5. ⏭️ Add monitoring and alerting

---

**Need Help?** Check `PHASE5_README.md` for detailed documentation.
