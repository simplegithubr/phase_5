# Phase 5 - Minikube + Dapr Complete Setup

## 🚀 NEW: Complete Solution with Real-Time WebSocket Updates

**Phase 5 is now complete with real-time updates!** We've added:
- ✅ **WebSocket Service** - Real-time task updates pushed to frontend
- ✅ **Backend Event Publishing** - All task operations publish events via Dapr
- ✅ **Frontend WebSocket Client** - TypeScript client with React hook
- ✅ **Service Invocation** - Dapr-based service-to-service communication
- ✅ **Complete Testing Guide** - Comprehensive end-to-end tests

### Quick Start (Complete Solution)

```powershell
# Deploy everything including WebSocket service
.\deploy-phase5-complete.ps1

# See comprehensive documentation
# - PHASE5_COMPLETE_SUMMARY.md - Complete overview
# - TESTING_GUIDE.md - Testing guide
# - backend-integration/INTEGRATION_GUIDE.md - Backend integration
# - frontend-integration/FRONTEND_GUIDE.md - Frontend integration
```

**📖 [Read the Complete Solution Guide →](./PHASE5_COMPLETE_SUMMARY.md)**

---

## Overview (Original Phase 5 Setup)

This is a **complete, production-ready setup** for Phase 5 of the Todo Chatbot Hackathon, running on **Minikube with Dapr** on Windows.

**What's Included:**
- ✅ 3 Consumer Microservices (Notification, Recurring Task, Audit Log)
- ✅ Kafka (Redpanda) for event streaming
- ✅ Postgres for state storage
- ✅ Dapr components (Pub/Sub, State Store, Cron, Secrets)
- ✅ Complete Kubernetes deployments
- ✅ Automated PowerShell scripts
- ✅ Testing and verification tools

---

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Minikube Cluster                          │
│                                                              │
│  ┌────────────────────────────────────────────────────┐    │
│  │              Dapr Control Plane                     │    │
│  │  (dapr-operator, dapr-sidecar-injector, etc.)      │    │
│  └────────────────────────────────────────────────────┘    │
│                                                              │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐    │
│  │ Notification │  │  Recurring   │  │  Audit Log   │    │
│  │   Service    │  │Task Service  │  │   Service    │    │
│  │              │  │              │  │              │    │
│  │ + Dapr       │  │ + Dapr       │  │ + Dapr       │    │
│  │   Sidecar    │  │   Sidecar    │  │   Sidecar    │    │
│  └──────┬───────┘  └──────┬───────┘  └──────┬───────┘    │
│         │                  │                  │             │
│         └──────────────────┼──────────────────┘             │
│                            │                                │
│                    ┌───────▼────────┐                      │
│                    │  Kafka Pub/Sub │                      │
│                    │   (Redpanda)   │                      │
│                    └────────────────┘                      │
│                                                              │
│                    ┌────────────────┐                      │
│                    │   Postgres     │                      │
│                    │  (State Store) │                      │
│                    └────────────────┘                      │
└─────────────────────────────────────────────────────────────┘
```

---

## Prerequisites

### Required Software

1. **Minikube** - Kubernetes cluster for local development
   - Download: https://minikube.sigs.k8s.io/docs/start/
   - Version: 1.30+

2. **kubectl** - Kubernetes CLI
   - Included with Minikube or download separately
   - Version: 1.27+

3. **Docker Desktop** - Container runtime
   - Download: https://www.docker.com/products/docker-desktop/
   - Version: 20.10+

4. **Dapr CLI** - Will be installed automatically by setup script
   - Version: 1.12+

### System Requirements

- **OS**: Windows 10/11
- **RAM**: 8GB minimum (16GB recommended)
- **CPU**: 4 cores minimum
- **Disk**: 20GB free space

---

## Quick Start (5 Steps)

### Step 1: Navigate to Setup Directory

```powershell
cd E:\hackthon2_all_phase\phase_5\minikube-dapr-setup\scripts
```

### Step 2: Run Complete Deployment

```powershell
.\deploy-all.ps1
```

**This single script will:**
1. Setup Minikube and Dapr
2. Build all Docker images
3. Deploy all services
4. Run verification tests

**Time**: ~15-20 minutes

---

## Manual Deployment (Step-by-Step)

If you prefer to run each step manually:

### Step 1: Setup Minikube and Dapr

```powershell
.\1-setup-minikube-dapr.ps1
```

**What it does:**
- Checks prerequisites (Minikube, kubectl, Docker, Dapr CLI)
- Starts Minikube with Docker driver
- Installs Dapr on Kubernetes
- Verifies Dapr control plane is running

**Expected output:**
```
✓ Minikube started
✓ Dapr installed and ready
```

### Step 2: Build Docker Images

```powershell
.\2-build-images.ps1
```

**What it does:**
- Sets Minikube Docker environment
- Builds notification-service image
- Builds recurring-task-service image
- Builds audit-log-service image

**Expected output:**
```
✓ notification-service built
✓ recurring-task-service built
✓ audit-log-service built
```

### Step 3: Deploy Phase 5 Services

```powershell
.\3-deploy-phase5.ps1
```

**What it does:**
- Deploys Dapr components (Pub/Sub, State Store, Cron, Secrets)
- Deploys infrastructure (Kafka, Postgres)
- Deploys Phase 5 services with Dapr sidecars
- Verifies deployment

**Expected output:**
```
✓ Kafka Pub/Sub component deployed
✓ Postgres State Store component deployed
✓ Cron Binding component deployed
✓ Kubernetes Secrets Store component deployed
✓ Kafka deployed
✓ Postgres deployed
✓ notification-service deployed
✓ recurring-task-service deployed
✓ audit-log-service deployed
```

### Step 4: Test Deployment

```powershell
.\4-test-phase5.ps1
```

**What it does:**
- Checks pod status
- Tests health endpoints
- Verifies Dapr components
- Shows recent logs

**Expected output:**
```
✓ notification-service : Running
✓ recurring-task-service : Running
✓ audit-log-service : Running
✓ notification-service is healthy
✓ recurring-task-service is healthy
✓ audit-log-service is healthy
```

---

## Testing Event Flow

### Send Test Event

```powershell
.\send-test-event.ps1
```

**What it does:**
- Publishes a test event to Kafka via Dapr
- Event type: `task.created`
- User ID: `test-user-123`
- Task ID: `101`

**Custom event:**
```powershell
.\send-test-event.ps1 -EventType "task.completed" -UserId "user-456" -TaskId 789
```

### View Logs

**All services:**
```powershell
.\view-logs.ps1 -Service all
```

**Specific service:**
```powershell
.\view-logs.ps1 -Service notification
.\view-logs.ps1 -Service recurring
.\view-logs.ps1 -Service audit
```

**Follow logs (live):**
```powershell
.\view-logs.ps1 -Service notification -Follow
```

**Dapr sidecar logs:**
```powershell
.\view-logs.ps1 -Service dapr
```

---

## Verification Checklist

After deployment, verify:

- [ ] All pods are running: `kubectl get pods`
- [ ] All services are healthy: `.\4-test-phase5.ps1`
- [ ] Dapr components exist: `kubectl get components`
- [ ] Can send test events: `.\send-test-event.ps1`
- [ ] Events appear in logs: `.\view-logs.ps1 -Service notification`
- [ ] Audit logs are stored: Check audit-log-service logs

---

## Troubleshooting

### Issue: Minikube won't start

**Error**: `minikube start` fails

**Solutions:**
```powershell
# Delete existing cluster and start fresh
minikube delete
minikube start --driver=docker --memory=4096 --cpus=2

# If Docker driver fails, try Hyper-V
minikube start --driver=hyperv --memory=4096 --cpus=2
```

### Issue: Pods stuck in "ImagePullBackOff"

**Error**: Pods can't pull images

**Solution:**
```powershell
# Rebuild images in Minikube's Docker environment
& minikube -p minikube docker-env --shell powershell | Invoke-Expression
.\2-build-images.ps1
```

### Issue: Dapr sidecar not injecting

**Error**: Pods don't have Dapr sidecar

**Solution:**
```powershell
# Verify Dapr is installed
kubectl get pods -n dapr-system

# Reinstall Dapr
dapr uninstall -k
dapr init -k
```

### Issue: Services can't connect to Kafka

**Error**: "Connection refused" to Kafka

**Solution:**
```powershell
# Check Kafka pod is running
kubectl get pods -l app=kafka

# Check Kafka logs
kubectl logs -l app=kafka

# Restart Kafka
kubectl delete pod -l app=kafka
```

### Issue: Health checks fail

**Error**: `curl http://localhost:8001/health` fails

**Solution:**
```powershell
# Check pod status
kubectl get pods -l app=notification-service

# Check pod logs
kubectl logs -l app=notification-service -c notification-service

# Port forward manually
kubectl port-forward svc/notification-service 8001:8001
```

---

## Cleanup

### Remove Phase 5 Deployment

```powershell
.\cleanup.ps1
```

**What it does:**
- Deletes all Phase 5 services
- Deletes infrastructure (Kafka, Postgres)
- Deletes Dapr components
- Keeps Minikube and Dapr control plane running

### Complete Cleanup (including Minikube)

```powershell
# Stop Minikube
minikube stop

# Delete Minikube cluster
minikube delete

# Uninstall Dapr
dapr uninstall -k
```

---

## Directory Structure

```
minikube-dapr-setup/
├── dapr-components/           # Dapr component definitions
│   ├── pubsub-kafka.yaml      # Kafka Pub/Sub component
│   ├── statestore-postgres.yaml # Postgres State Store
│   ├── cron-binding.yaml      # Cron binding for recurring tasks
│   └── secretstore-kubernetes.yaml # Kubernetes secrets
│
├── services/                  # Service source code
│   ├── notification-service/
│   │   ├── app.py            # Flask application
│   │   ├── requirements.txt  # Python dependencies
│   │   └── Dockerfile        # Container image
│   ├── recurring-task-service/
│   │   ├── app.py
│   │   ├── requirements.txt
│   │   └── Dockerfile
│   └── audit-log-service/
│       ├── app.py
│       ├── requirements.txt
│       └── Dockerfile
│
├── charts/phase5/             # Kubernetes deployments
│   ├── notification-service.yaml
│   ├── recurring-task-service.yaml
│   ├── audit-log-service.yaml
│   ├── kafka.yaml
│   └── postgres.yaml
│
└── scripts/                   # PowerShell automation scripts
    ├── 1-setup-minikube-dapr.ps1  # Setup Minikube and Dapr
    ├── 2-build-images.ps1         # Build Docker images
    ├── 3-deploy-phase5.ps1        # Deploy services
    ├── 4-test-phase5.ps1          # Test deployment
    ├── deploy-all.ps1             # Complete deployment
    ├── cleanup.ps1                # Remove deployment
    ├── view-logs.ps1              # View service logs
    └── send-test-event.ps1        # Send test events
```

---

## Service Details

### Notification Service (Port 8001)

**Purpose**: Send notifications for task events

**Endpoints**:
- `GET /health` - Health check
- `GET /dapr/subscribe` - Dapr subscription configuration
- `POST /task-events` - Event handler (called by Dapr)

**Events consumed**:
- `task.created`
- `task.updated`
- `task.completed`
- `reminder.triggered`

### Recurring Task Service (Port 8002)

**Purpose**: Create next task when recurring task is completed

**Endpoints**:
- `GET /health` - Health check
- `GET /dapr/subscribe` - Dapr subscription configuration
- `POST /task-completed` - Event handler
- `POST /cron` - Cron trigger handler

**Events consumed**:
- `task.completed`

**Cron schedule**: Every 1 minute

### Audit Log Service (Port 8003)

**Purpose**: Log all task events for compliance

**Endpoints**:
- `GET /health` - Health check
- `GET /dapr/subscribe` - Dapr subscription configuration
- `POST /audit-event` - Event handler
- `GET /audit-logs` - Query audit logs
- `GET /audit-logs/stats` - Get statistics

**Events consumed**: ALL events from `task-events` topic

**Storage**: Dapr State Store (Postgres)

---

## Next Steps

1. **Integrate with Phase 4 Backend**
   - Update Phase 4 backend to publish events to Kafka
   - Ensure events match the schema expected by Phase 5 services

2. **Add Real Notifications**
   - Integrate SendGrid for email notifications
   - Integrate Twilio for SMS notifications
   - Add push notification support

3. **Enhance Recurring Tasks**
   - Add complex recurrence patterns
   - Handle timezone conversions
   - Add recurrence end dates

4. **Production Readiness**
   - Add monitoring (Prometheus + Grafana)
   - Add distributed tracing (Jaeger)
   - Add alerting (AlertManager)
   - Configure resource limits and autoscaling

---

## Support

**Issues?** Check the troubleshooting section above.

**Questions?** Review the architecture and service details.

**Need help?** Check Dapr documentation: https://docs.dapr.io/

---

## Summary

✅ **Complete Minikube + Dapr setup for Phase 5**
✅ **3 consumer microservices with Dapr sidecars**
✅ **Kafka event streaming via Dapr Pub/Sub**
✅ **Postgres state storage via Dapr State Store**
✅ **Automated deployment scripts**
✅ **Testing and verification tools**
✅ **Production-ready architecture**

**Ready to deploy!** Run `.\deploy-all.ps1` to get started.
