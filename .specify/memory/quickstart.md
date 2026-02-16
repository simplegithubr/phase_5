# Phase 5 Quickstart Guide

## Overview
This guide provides step-by-step instructions to set up and run the Phase 5 event-driven todo application locally using Minikube, Dapr, and Redpanda.

## Prerequisites
- Docker Desktop or Docker Engine
- Minikube
- kubectl
- Dapr CLI
- Python 3.9+ with Poetry
- Node.js 18+

## Local Development Setup

### 1. Clone and Initialize Repository
```bash
git clone <repository-url>
cd phase_5
poetry install
cd frontend && npm install
```

### 2. Start Minikube Cluster
```bash
minikube start --memory=8192 --cpus=4
minikube addons enable ingress
```

### 3. Install Dapr on Minikube
```bash
dapr init -k
kubectl wait --for=condition=ready pod -l app=dapr-operator --timeout=300s
```

### 4. Deploy Redpanda (Kafka-compatible)
```bash
kubectl apply -f https://github.com/redpanda-data/redpanda/releases/latest/download/redpanda-console.yaml
kubectl wait --for=condition=ready pod -l app=redpanda-statefulset --timeout=600s
```

### 5. Configure Dapr Components
Create Dapr component files:

**Pub/Sub Component (dapr/components/pubsub.yaml):**
```yaml
apiVersion: dapr.io/v1alpha1
kind: Component
metadata:
  name: kafka-pubsub
spec:
  type: pubsub.kafka
  version: v1
  metadata:
  - name: brokers
    value: "redpanda:9092"
  - name: authRequired
    value: "false"
```

Apply the component:
```bash
kubectl apply -f dapr/components/pubsub.yaml
```

### 6. Deploy Phase 4 Backend Services
```bash
kubectl apply -f k8s/backend-deployment.yaml
kubectl apply -f k8s/backend-service.yaml
```

### 7. Deploy Phase 5 Event-Driven Services
```bash
kubectl apply -f k8s/recurrence-service.yaml
kubectl apply -f k8s/reminder-service.yaml
kubectl apply -f k8s/notification-service.yaml
```

### 8. Verify Deployments
```bash
kubectl get pods
kubectl get services
dapr status -k
```

## Development Workflow

### Backend Development
1. Make changes to backend code
2. Rebuild Docker image:
   ```bash
   docker build -t todo-backend:latest -f backend/Dockerfile .
   ```
3. Redeploy to Minikube:
   ```bash
   kubectl set image deployment/todo-backend todo-backend=todo-backend:latest
   ```

### Event Testing
1. Monitor events in Dapr dashboard:
   ```bash
   dapr dashboard
   ```
2. Check logs of event-consuming services:
   ```bash
   kubectl logs -f deployment/recurrence-service
   kubectl logs -f deployment/reminder-service
   ```

### Frontend Development
1. Run frontend locally for development:
   ```bash
   cd frontend
   npm run dev
   ```
2. Access via localhost:3000 (will connect to backend services in Minikube)

## Testing Event Flows

### Test Recurring Tasks
1. Create a task with recurrence pattern via API:
   ```bash
   curl -X POST http://localhost:3000/api/tasks \
     -H "Authorization: Bearer <your-jwt-token>" \
     -H "Content-Type: application/json" \
     -d '{
       "title": "Weekly Meeting",
       "due_date": "2023-12-01T10:00:00Z",
       "recurrence_pattern": {
         "type": "weekly",
         "interval": 1,
         "days_of_week": [1],
         "occurrence_count": 10
       }
     }'
   ```
2. Verify recurrence service generates new tasks

### Test Reminders
1. Create a task with reminder:
   ```bash
   curl -X POST http://localhost:3000/api/tasks/<task-id>/remind \
     -H "Authorization: Bearer <your-jwt-token>" \
     -H "Content-Type: application/json" \
     -d '{
       "reminder_time": "PT24H",
       "channel": "push"
     }'
   ```
2. Check reminder service triggers appropriately

## Deployment to DigitalOcean Kubernetes (DOKS)

### 1. Set Up DOKS Cluster
```bash
# Create cluster via DO dashboard or CLI
doctl kubernetes cluster create phase-5-cluster --region sfo3
```

### 2. Install Dapr and Dependencies
```bash
# Install Dapr
helm repo add dapr https://dapr.github.io/helm-charts
helm repo update
helm install dapr dapr/dapr --namespace=dapr-system --create-namespace --wait

# Deploy production-grade Kafka (or Redpanda Cloud)
# Configure secrets for production
kubectl create secret generic dapr-secrets --from-literal="db-password=<password>"
```

### 3. Deploy Applications
```bash
kubectl apply -f k8s/prod/
```

### 4. Configure Production DNS and SSL
```bash
kubectl apply -f k8s/ingress-prod.yaml
```

## Troubleshooting

### Common Issues
1. **Dapr sidecar not injected**: Ensure namespace has `dapr.io/enabled: "true"` annotation
2. **Event delivery failures**: Check Dapr component configuration and network connectivity
3. **Service communication**: Verify Dapr service invocation is working properly

### Useful Commands
```bash
# Check Dapr sidecars
kubectl get pods -o=jsonpath='{range .items[*]}{@.metadata.name}:{@.spec.containers[*].name}{"\n"}{end}'

# Monitor Dapr logs
kubectl logs -l app=myapp -c daprd

# Check event subscriptions
dapr components -k | grep pubsub
```

## Next Steps
- Implement monitoring and observability
- Set up automated testing pipeline
- Configure backup and disaster recovery
- Optimize resource allocations based on usage patterns