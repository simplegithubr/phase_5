# Manual Minikube Recovery Required

## Current Situation
The Minikube cluster is stuck in a startup loop and the Docker daemon is not responding properly. Automated recovery attempts have failed.

## Manual Recovery Steps

### Step 1: Stop All Minikube Processes
```bash
# Open a new PowerShell/CMD window as Administrator
minikube stop
```

### Step 2: Manually Remove Minikube Container
```bash
# List Docker containers
docker ps -a | grep minikube

# Force remove the Minikube container
docker rm -f minikube

# Verify it's removed
docker ps -a | grep minikube
```

### Step 3: Restart Docker Desktop
1. Right-click Docker Desktop icon in system tray
2. Select "Restart Docker Desktop"
3. Wait for Docker to fully restart (green icon)

### Step 4: Delete Minikube Cluster Completely
```bash
minikube delete --all --purge
```

### Step 5: Start Fresh Minikube Cluster
```bash
# Start with default settings
minikube start

# Wait for it to complete (should take 2-3 minutes)
# You should see: "Done! kubectl is now configured to use 'minikube' cluster"
```

### Step 6: Verify Cluster is Healthy
```bash
# Check node status
kubectl get nodes
# Should show: minikube   Ready   control-plane   <age>   <version>

# Check system pods
kubectl get pods -A
# All pods should be Running
```

### Step 7: Install Dapr
```bash
# Initialize Dapr on Kubernetes
dapr init -k

# Wait for Dapr to be ready
kubectl wait --for=condition=ready pod -l app=dapr-operator -n dapr-system --timeout=120s

# Verify Dapr installation
kubectl get pods -n dapr-system
# Should show 5 pods all Running
```

### Step 8: Apply Dapr Components
```bash
cd E:\hackthon2_all_phase\phase_5

# Apply Kafka pubsub component
kubectl apply -f ./dapr/components/pubsub.yaml

# Verify
kubectl get components -A
```

### Step 9: Deploy Infrastructure
```bash
# Deploy Postgres
kubectl apply -f ./k8s/database-deployment.yaml

# Deploy Kafka (if you have this file)
# kubectl apply -f ./k8s/kafka-deployment.yaml

# Wait for infrastructure
kubectl wait --for=condition=ready pod -l app=postgres --timeout=120s
```

### Step 10: Create Backend Secrets
```bash
kubectl apply -f ./k8s/todo-backend-secrets.yaml
```

### Step 11: Deploy Phase 5 Services
```bash
# Deploy all Phase 5 services
kubectl apply -f ./k8s/backend-deployment.yaml
kubectl apply -f ./k8s/frontend-deployment.yaml
kubectl apply -f ./k8s/websocket-service-deployment.yaml
kubectl apply -f ./k8s/notification-service-deployment.yaml
kubectl apply -f ./k8s/recurring-task-service-deployment.yaml
kubectl apply -f ./k8s/audit-log-service-deployment.yaml

# Wait 30 seconds for pods to start
sleep 30

# Check pod status
kubectl get pods -n default
```

### Step 12: Verify Phase 5 Architecture

**Expected Pod Status:**
```
NAME                                        READY   STATUS    RESTARTS   AGE
audit-log-service-xxx                       2/2     Running   0          30s
kafka-xxx                                   1/1     Running   0          2m
notification-service-xxx                    2/2     Running   0          30s
postgres-xxx                                1/1     Running   0          2m
recurring-task-service-xxx                  2/2     Running   0          30s
todo-backend-deployment-xxx                 2/2     Running   0          30s
todo-frontend-deployment-xxx                1/1     Running   0          30s
websocket-service-xxx                       2/2     Running   0          30s
```

**All Dapr-enabled services should show 2/2 (app container + daprd sidecar)**

### Step 13: Test End-to-End Functionality

```bash
# Get service URLs
minikube service list

# Port forward backend
kubectl port-forward svc/todo-backend-service 8000:8000

# In another terminal, test backend
curl http://localhost:8000/health

# Check consumer service logs
kubectl logs -l app=notification-service -c notification-service --tail=20
kubectl logs -l app=audit-log-service -c audit-log-service --tail=20
kubectl logs -l app=recurring-task-service -c recurring-task-service --tail=20

# Create a test task via backend API and verify:
# 1. Backend publishes event to Kafka
# 2. Notification service logs the event
# 3. Audit log service records the event
```

## Troubleshooting

### If Minikube won't start:
```bash
# Check Docker Desktop is running
docker ps

# Check Minikube logs
minikube logs

# Try with more resources (if available)
minikube start --memory=4096 --cpus=2
```

### If pods are stuck in Pending:
```bash
# Check events
kubectl get events -n default --sort-by='.lastTimestamp' | tail -20

# Check pod details
kubectl describe pod <pod-name> -n default
```

### If Dapr sidecars not injecting:
```bash
# Verify Dapr is running
kubectl get pods -n dapr-system

# Check pod has Dapr annotations
kubectl get pod <pod-name> -o yaml | grep dapr

# Restart the pod
kubectl delete pod <pod-name> -n default
```

## Configuration Files Already Fixed

All configuration files have been updated and are ready to deploy:

✅ `k8s/backend-deployment.yaml` - Fixed DATABASE_URL and namespace
✅ `k8s/frontend-deployment.yaml` - Fixed namespace
✅ `k8s/websocket-service-deployment.yaml` - Fixed namespace
✅ `k8s/notification-service-deployment.yaml` - Ready to deploy
✅ `k8s/recurring-task-service-deployment.yaml` - Ready to deploy
✅ `k8s/audit-log-service-deployment.yaml` - Ready to deploy
✅ `k8s/todo-backend-secrets.yaml` - Ready to apply

## Next Steps After Recovery

Once the cluster is healthy and all pods are running (2/2), verify Phase 5 functionality:

1. **Backend publishes to Kafka** - Check backend logs for Kafka publish messages
2. **Consumer services receive events** - Check notification/audit/recurring logs
3. **WebSocket updates work** - Test real-time updates via WebSocket
4. **All pods healthy** - All should show 2/2 READY status

The architecture is now correctly configured to match the Phase 5 design document.
