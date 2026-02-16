# Phase 5 Deployment - After Docker Restart

## Quick Start

After restarting Docker Desktop, run ONE of these commands:

### Windows (PowerShell)
```powershell
cd E:\hackthon2_all_phase\phase_5
.\deploy_phase5_after_restart.ps1
```

### Linux/Mac (Bash)
```bash
cd /path/to/phase_5
chmod +x deploy_phase5_after_restart.sh
./deploy_phase5_after_restart.sh
```

## What the Script Does

The deployment script automates the complete Phase 5 setup:

1. ✅ Cleans up any existing Minikube state
2. ✅ Starts fresh Minikube cluster
3. ✅ Verifies Kubernetes is healthy
4. ✅ Installs Dapr on Kubernetes
5. ✅ Waits for Dapr to be ready
6. ✅ Applies Dapr Kafka pubsub component
7. ✅ Deploys Postgres database
8. ✅ Creates backend secrets
9. ✅ Deploys all Phase 5 services (with fixed configurations)
10. ✅ Verifies deployment status
11. ✅ Shows service URLs

**Total time: ~6-8 minutes**

## Expected Output

You should see:
```
==========================================
Phase 5 Deployment Complete!
==========================================

Next steps:
1. Verify all pods show 2/2 READY (for Dapr-enabled services)
2. Test backend: kubectl port-forward svc/todo-backend-service 8000:8000
3. Check logs: kubectl logs -l app=notification-service -c notification-service --tail=20
```

## Verify Deployment

### Check Pod Status
```bash
kubectl get pods -n default
```

**Expected:**
```
NAME                                        READY   STATUS    RESTARTS   AGE
audit-log-service-xxx                       2/2     Running   0          1m
notification-service-xxx                    2/2     Running   0          1m
postgres-xxx                                1/1     Running   0          2m
recurring-task-service-xxx                  2/2     Running   0          1m
todo-backend-deployment-xxx                 2/2     Running   0          1m
todo-frontend-deployment-xxx                1/1     Running   0          1m
websocket-service-xxx                       2/2     Running   0          1m
```

### Test Backend Connection
```bash
kubectl port-forward svc/todo-backend-service 8000:8000
```

In another terminal:
```bash
curl http://localhost:8000/health
```

### Test Event Flow

1. **Watch notification service logs:**
```bash
kubectl logs -l app=notification-service -c notification-service -f
```

2. **Create a test task (in another terminal):**
```bash
kubectl port-forward svc/todo-backend-service 8000:8000 &
curl -X POST http://localhost:8000/api/tasks \
  -H "Content-Type: application/json" \
  -d '{"title": "Test Phase 5", "description": "Testing event flow"}'
```

3. **Verify logs show:**
   - Notification service: "📧 NOTIFICATION: New task created"
   - Audit log service: "📝 AUDIT LOG: TASK_CREATED"

## Troubleshooting

### If script fails at Minikube start
```bash
# Check Docker is running
docker ps

# Try with more verbose output
minikube start --alsologtostderr -v=7
```

### If pods are stuck in Pending
```bash
# Check events
kubectl get events -n default --sort-by='.lastTimestamp' | tail -20

# Check pod details
kubectl describe pod <pod-name> -n default
```

### If Dapr sidecars not injecting (pods show 1/2)
```bash
# Verify Dapr is running
kubectl get pods -n dapr-system

# Check Dapr components
kubectl get components -A

# Restart the pod
kubectl delete pod <pod-name> -n default
```

### If backend cannot connect to database
```bash
# Check backend logs
kubectl logs -l app=todo-backend -c todo-backend --tail=50

# Verify Postgres service
kubectl get svc postgres -n default

# Test connectivity
kubectl exec -it <backend-pod> -c todo-backend -- ping postgres
```

## Manual Deployment (If Script Fails)

If the automated script fails, you can deploy manually:

```bash
# 1. Clean up
minikube delete --all --purge

# 2. Start Minikube
minikube start

# 3. Install Dapr
dapr init -k
kubectl wait --for=condition=ready pod -l app=dapr-operator -n dapr-system --timeout=180s

# 4. Apply Dapr components
kubectl apply -f ./dapr/components/pubsub.yaml

# 5. Deploy infrastructure
kubectl apply -f ./k8s/database-deployment.yaml
kubectl wait --for=condition=ready pod -l app=postgres --timeout=120s

# 6. Create secrets
kubectl apply -f ./k8s/todo-backend-secrets.yaml

# 7. Deploy services
kubectl apply -f ./k8s/backend-deployment.yaml
kubectl apply -f ./k8s/frontend-deployment.yaml
kubectl apply -f ./k8s/websocket-service-deployment.yaml
kubectl apply -f ./k8s/notification-service-deployment.yaml
kubectl apply -f ./k8s/recurring-task-service-deployment.yaml
kubectl apply -f ./k8s/audit-log-service-deployment.yaml

# 8. Wait and verify
sleep 30
kubectl get pods -n default
```

## Configuration Files Used

All files have been fixed and are ready:

- ✅ `k8s/backend-deployment.yaml` - Fixed DATABASE_URL and namespace
- ✅ `k8s/frontend-deployment.yaml` - Fixed namespace
- ✅ `k8s/websocket-service-deployment.yaml` - Fixed namespace
- ✅ `k8s/notification-service-deployment.yaml` - Ready
- ✅ `k8s/recurring-task-service-deployment.yaml` - Ready
- ✅ `k8s/audit-log-service-deployment.yaml` - Ready
- ✅ `k8s/database-deployment.yaml` - Ready
- ✅ `k8s/todo-backend-secrets.yaml` - Ready
- ✅ `dapr/components/pubsub.yaml` - Ready

## Success Criteria

Phase 5 is working when:

1. ✅ All pods show READY status (2/2 for Dapr-enabled)
2. ✅ Backend connects to Postgres (no errors in logs)
3. ✅ Backend publishes events to Kafka
4. ✅ Notification service logs events
5. ✅ Audit log service records events
6. ✅ WebSocket service broadcasts updates
7. ✅ No CrashLoopBackOff pods

## Support

If you encounter issues:

1. Check the logs: `kubectl logs <pod-name> -c <container-name>`
2. Check events: `kubectl get events -n default --sort-by='.lastTimestamp'`
3. Describe pod: `kubectl describe pod <pod-name> -n default`
4. Review `WORK_COMPLETE_SUMMARY.md` for detailed troubleshooting

---

**All configuration work is complete. Just restart Docker and run the script!**
