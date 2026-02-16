# Kubernetes Cluster Recovery and Phase 5 Deployment

## Current Status
The Minikube cluster experienced resource exhaustion and needs to be fully recovered.

## Recovery Steps

### 1. Stop All Minikube Processes
```bash
# Force stop any running Minikube processes
minikube stop
# Wait 10 seconds
# Delete the cluster completely
minikube delete --all --purge
```

### 2. Restart Minikube Fresh
```bash
# Start with default settings
minikube start

# Verify cluster is healthy
kubectl get nodes
kubectl get pods -A
```

### 3. Install Dapr
```bash
# Install Dapr CLI if not already installed
# Then initialize Dapr on Kubernetes
dapr init -k

# Verify Dapr installation
kubectl get pods -n dapr-system
```

### 4. Apply Dapr Components
```bash
# Apply Kafka pubsub component
kubectl apply -f ./dapr/components/pubsub.yaml

# Verify components
kubectl get components -A
```

### 5. Deploy Infrastructure Services
```bash
# Deploy Postgres
kubectl apply -f ./k8s/database-deployment.yaml

# Deploy Kafka
kubectl apply -f ./k8s/kafka-deployment.yaml

# Wait for infrastructure to be ready
kubectl wait --for=condition=ready pod -l app=postgres --timeout=120s
kubectl wait --for=condition=ready pod -l app=kafka --timeout=120s
```

### 6. Create Backend Secrets
```bash
kubectl apply -f ./k8s/todo-backend-secrets.yaml
```

### 7. Deploy Phase 5 Services
```bash
# Deploy backend
kubectl apply -f ./k8s/backend-deployment.yaml

# Deploy frontend
kubectl apply -f ./k8s/frontend-deployment.yaml

# Deploy WebSocket service
kubectl apply -f ./k8s/websocket-service-deployment.yaml

# Deploy consumer microservices
kubectl apply -f ./k8s/notification-service-deployment.yaml
kubectl apply -f ./k8s/recurring-task-service-deployment.yaml
kubectl apply -f ./k8s/audit-log-service-deployment.yaml
```

### 8. Verify Deployment
```bash
# Check all pods are running (should show 2/2 for Dapr-enabled pods)
kubectl get pods -n default

# Check services
kubectl get svc -n default

# Check Dapr components
kubectl get components -A
```

### 9. Test Phase 5 Functionality
```bash
# Get service URLs
minikube service list

# Test backend health
kubectl port-forward svc/todo-backend-service 8000:8000
curl http://localhost:8000/health

# Test WebSocket service
kubectl port-forward svc/websocket-service 8004:8004

# Check consumer service logs
kubectl logs -l app=notification-service -c notification-service --tail=50
kubectl logs -l app=audit-log-service -c audit-log-service --tail=50
kubectl logs -l app=recurring-task-service -c recurring-task-service --tail=50
```

## Configuration Changes Made

### Fixed Issues:
1. ✅ Backend database connection: Changed from `todo-database-service` to `postgres`
2. ✅ All services moved to `default` namespace (where Dapr components are configured)
3. ✅ Removed duplicate Phase 4 Helm deployments
4. ✅ Backend secrets created in default namespace

### Files Updated:
- `k8s/backend-deployment.yaml` - namespace and DATABASE_URL fixed
- `k8s/frontend-deployment.yaml` - namespace fixed
- `k8s/websocket-service-deployment.yaml` - namespace fixed

## Expected Final State

After successful deployment, you should have:

**Infrastructure (default namespace):**
- postgres (1/1 Running)
- kafka (1/1 Running)

**Phase 5 Services (default namespace):**
- todo-backend-deployment (2/2 Running) - with Dapr sidecar
- todo-frontend-deployment (1/1 Running)
- websocket-service (2/2 Running) - with Dapr sidecar
- notification-service (2/2 Running) - with Dapr sidecar
- recurring-task-service (2/2 Running) - with Dapr sidecar
- audit-log-service (2/2 Running) - with Dapr sidecar

**Dapr System (dapr-system namespace):**
- dapr-operator (1/1 Running)
- dapr-sentry (1/1 Running)
- dapr-placement-server (1/1 Running)
- dapr-sidecar-injector (1/1 Running)
- dapr-dashboard (1/1 Running)

## Troubleshooting

If pods are stuck in Pending/ContainerCreating:
```bash
# Check events
kubectl get events -n default --sort-by='.lastTimestamp'

# Check pod details
kubectl describe pod <pod-name> -n default

# Check Docker daemon in Minikube
minikube ssh "systemctl status docker"
```

If Dapr sidecars are not injecting:
```bash
# Verify Dapr is running
kubectl get pods -n dapr-system

# Check Dapr components
kubectl get components -A

# Verify pod annotations
kubectl get pod <pod-name> -o yaml | grep dapr
```
