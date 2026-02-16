# Python Examples for Dapr Pub/Sub

## Publishing Events to Kafka via Dapr

### Example 1: Publish Task Created Event

```python
import requests
import json
from datetime import datetime

# Dapr configuration
DAPR_HTTP_PORT = 3500
PUBSUB_NAME = "kafka-pubsub"
TOPIC_NAME = "task-events"

def publish_task_created_event(user_id: str, task_id: int, title: str):
    """Publish a task.created event to Kafka via Dapr"""

    # Event payload
    event_data = {
        "event_type": "task.created",
        "user_id": user_id,
        "task_id": str(task_id),
        "title": title,
        "description": "Sample task description",
        "timestamp": datetime.utcnow().isoformat() + "Z",
        "priority": "high",
        "due_date": "2026-02-08T18:00:00.000Z",
        "tags": ["sample", "test"]
    }

    # Dapr publish URL
    publish_url = f"http://localhost:{DAPR_HTTP_PORT}/v1.0/publish/{PUBSUB_NAME}/{TOPIC_NAME}"

    # Publish event
    response = requests.post(publish_url, json=event_data)

    if response.status_code in [200, 204]:
        print(f"✓ Event published successfully: {event_data['event_type']}")
        return True
    else:
        print(f"✗ Failed to publish event: {response.status_code} - {response.text}")
        return False

# Usage
if __name__ == "__main__":
    publish_task_created_event("user-123", 456, "Buy groceries")
```

### Example 2: Publish Task Completed Event

```python
def publish_task_completed_event(user_id: str, task_id: int):
    """Publish a task.completed event to Kafka via Dapr"""

    event_data = {
        "event_type": "task.completed",
        "user_id": user_id,
        "task_id": str(task_id),
        "timestamp": datetime.utcnow().isoformat() + "Z",
        "completion_time": datetime.utcnow().isoformat() + "Z"
    }

    publish_url = f"http://localhost:{DAPR_HTTP_PORT}/v1.0/publish/{PUBSUB_NAME}/{TOPIC_NAME}"

    response = requests.post(publish_url, json=event_data)

    if response.status_code in [200, 204]:
        print(f"✓ Task completed event published for task {task_id}")
        return True
    else:
        print(f"✗ Failed to publish event: {response.text}")
        return False

# Usage
publish_task_completed_event("user-123", 456)
```

### Example 3: Publish Multiple Events

```python
def publish_multiple_events():
    """Publish multiple events in sequence"""

    events = [
        {
            "event_type": "task.created",
            "user_id": "user-123",
            "task_id": "101",
            "title": "Task 1",
            "timestamp": datetime.utcnow().isoformat() + "Z"
        },
        {
            "event_type": "task.created",
            "user_id": "user-123",
            "task_id": "102",
            "title": "Task 2",
            "timestamp": datetime.utcnow().isoformat() + "Z"
        },
        {
            "event_type": "task.updated",
            "user_id": "user-123",
            "task_id": "101",
            "updated_fields": {"priority": "high"},
            "timestamp": datetime.utcnow().isoformat() + "Z"
        }
    ]

    publish_url = f"http://localhost:{DAPR_HTTP_PORT}/v1.0/publish/{PUBSUB_NAME}/{TOPIC_NAME}"

    for event in events:
        response = requests.post(publish_url, json=event)
        if response.status_code in [200, 204]:
            print(f"✓ Published: {event['event_type']} for task {event['task_id']}")
        else:
            print(f"✗ Failed: {event['event_type']}")

# Usage
publish_multiple_events()
```

---

## Subscribing to Events via Dapr

### Example 1: Flask App with Dapr Subscription

```python
from flask import Flask, request, jsonify
from cloudevents.http import from_http
import json

app = Flask(__name__)

PUBSUB_NAME = "kafka-pubsub"
TOPIC_NAME = "task-events"

@app.route('/dapr/subscribe', methods=['GET'])
def subscribe():
    """Tell Dapr which topics to subscribe to"""
    subscriptions = [
        {
            "pubsubname": PUBSUB_NAME,
            "topic": TOPIC_NAME,
            "route": "/task-events"
        }
    ]
    return jsonify(subscriptions), 200

@app.route('/task-events', methods=['POST'])
def handle_task_event():
    """Handle incoming task events"""
    try:
        # Parse CloudEvent
        event = from_http(request.headers, request.get_data())
        event_data = json.loads(event.data)

        event_type = event_data.get("event_type")
        user_id = event_data.get("user_id")
        task_id = event_data.get("task_id")

        print(f"📧 Received: {event_type} for task {task_id}, user {user_id}")

        # Process event based on type
        if event_type == "task.created":
            handle_task_created(event_data)
        elif event_type == "task.completed":
            handle_task_completed(event_data)

        return jsonify({"status": "SUCCESS"}), 200

    except Exception as e:
        print(f"Error: {str(e)}")
        return jsonify({"status": "DROP"}), 200

def handle_task_created(event_data):
    """Handle task.created event"""
    title = event_data.get("title")
    print(f"New task created: {title}")
    # Add your logic here

def handle_task_completed(event_data):
    """Handle task.completed event"""
    task_id = event_data.get("task_id")
    print(f"Task {task_id} completed!")
    # Add your logic here

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8001)
```

---

## Using Dapr State Store

### Example 1: Save State

```python
import requests

DAPR_HTTP_PORT = 3500
STATE_STORE_NAME = "statestore"

def save_state(key: str, value: dict):
    """Save state to Dapr state store (Postgres)"""

    state_url = f"http://localhost:{DAPR_HTTP_PORT}/v1.0/state/{STATE_STORE_NAME}"

    state_data = [{
        "key": key,
        "value": value
    }]

    response = requests.post(state_url, json=state_data)

    if response.status_code in [200, 201, 204]:
        print(f"✓ State saved: {key}")
        return True
    else:
        print(f"✗ Failed to save state: {response.text}")
        return False

# Usage
save_state("task-456", {
    "title": "Buy groceries",
    "status": "pending",
    "user_id": "user-123"
})
```

### Example 2: Get State

```python
def get_state(key: str):
    """Get state from Dapr state store"""

    state_url = f"http://localhost:{DAPR_HTTP_PORT}/v1.0/state/{STATE_STORE_NAME}/{key}"

    response = requests.get(state_url)

    if response.status_code == 200 and response.text:
        data = response.json()
        print(f"✓ State retrieved: {key}")
        return data
    else:
        print(f"✗ State not found: {key}")
        return None

# Usage
task_data = get_state("task-456")
if task_data:
    print(f"Task title: {task_data['title']}")
```

### Example 3: Delete State

```python
def delete_state(key: str):
    """Delete state from Dapr state store"""

    state_url = f"http://localhost:{DAPR_HTTP_PORT}/v1.0/state/{STATE_STORE_NAME}/{key}"

    response = requests.delete(state_url)

    if response.status_code in [200, 204]:
        print(f"✓ State deleted: {key}")
        return True
    else:
        print(f"✗ Failed to delete state: {response.text}")
        return False

# Usage
delete_state("task-456")
```

---

## Using Dapr Service Invocation

### Example: Call Another Service via Dapr

```python
def call_audit_service(method: str, data: dict):
    """Call audit-log-service via Dapr service invocation"""

    DAPR_HTTP_PORT = 3500
    APP_ID = "audit-log-service"

    invoke_url = f"http://localhost:{DAPR_HTTP_PORT}/v1.0/invoke/{APP_ID}/method/{method}"

    response = requests.post(invoke_url, json=data)

    if response.status_code == 200:
        print(f"✓ Service invocation successful")
        return response.json()
    else:
        print(f"✗ Service invocation failed: {response.text}")
        return None

# Usage
result = call_audit_service("audit-logs/stats", {})
if result:
    print(f"Total events: {result['total_events']}")
```

---

## Complete Example: Task Event Publisher

```python
"""
Complete example: Publish task events to Kafka via Dapr
"""
import requests
import json
from datetime import datetime
from typing import Dict, Any

class TaskEventPublisher:
    def __init__(self, dapr_port: int = 3500):
        self.dapr_port = dapr_port
        self.pubsub_name = "kafka-pubsub"
        self.topic_name = "task-events"
        self.base_url = f"http://localhost:{dapr_port}"

    def publish_event(self, event_data: Dict[str, Any]) -> bool:
        """Publish event to Kafka via Dapr"""
        publish_url = f"{self.base_url}/v1.0/publish/{self.pubsub_name}/{self.topic_name}"

        try:
            response = requests.post(publish_url, json=event_data, timeout=5)

            if response.status_code in [200, 204]:
                print(f"✓ Published: {event_data['event_type']}")
                return True
            else:
                print(f"✗ Failed: {response.status_code} - {response.text}")
                return False

        except requests.exceptions.RequestException as e:
            print(f"✗ Error: {str(e)}")
            return False

    def task_created(self, user_id: str, task_id: int, title: str, **kwargs):
        """Publish task.created event"""
        event = {
            "event_type": "task.created",
            "user_id": user_id,
            "task_id": str(task_id),
            "title": title,
            "timestamp": datetime.utcnow().isoformat() + "Z",
            **kwargs
        }
        return self.publish_event(event)

    def task_updated(self, user_id: str, task_id: int, updated_fields: Dict[str, Any]):
        """Publish task.updated event"""
        event = {
            "event_type": "task.updated",
            "user_id": user_id,
            "task_id": str(task_id),
            "updated_fields": updated_fields,
            "timestamp": datetime.utcnow().isoformat() + "Z"
        }
        return self.publish_event(event)

    def task_completed(self, user_id: str, task_id: int):
        """Publish task.completed event"""
        event = {
            "event_type": "task.completed",
            "user_id": user_id,
            "task_id": str(task_id),
            "completion_time": datetime.utcnow().isoformat() + "Z",
            "timestamp": datetime.utcnow().isoformat() + "Z"
        }
        return self.publish_event(event)

    def task_deleted(self, user_id: str, task_id: int):
        """Publish task.deleted event"""
        event = {
            "event_type": "task.deleted",
            "user_id": user_id,
            "task_id": str(task_id),
            "timestamp": datetime.utcnow().isoformat() + "Z"
        }
        return self.publish_event(event)

# Usage
if __name__ == "__main__":
    publisher = TaskEventPublisher()

    # Publish task created
    publisher.task_created(
        user_id="user-123",
        task_id=456,
        title="Buy groceries",
        description="Milk, eggs, bread",
        priority="high"
    )

    # Publish task updated
    publisher.task_updated(
        user_id="user-123",
        task_id=456,
        updated_fields={"priority": "medium"}
    )

    # Publish task completed
    publisher.task_completed(user_id="user-123", task_id=456)
```

---

## Testing Script

```python
"""
Test script to verify Phase 5 deployment
"""
import requests
import time

def test_health_checks():
    """Test health endpoints of all services"""
    services = {
        "notification-service": 8001,
        "recurring-task-service": 8002,
        "audit-log-service": 8003
    }

    print("Testing health checks...")
    for service, port in services.items():
        try:
            response = requests.get(f"http://localhost:{port}/health", timeout=5)
            if response.status_code == 200:
                print(f"✓ {service}: healthy")
            else:
                print(f"✗ {service}: unhealthy ({response.status_code})")
        except Exception as e:
            print(f"✗ {service}: error - {str(e)}")

def test_event_flow():
    """Test end-to-end event flow"""
    print("\nTesting event flow...")

    publisher = TaskEventPublisher()

    # Publish test event
    success = publisher.task_created(
        user_id="test-user",
        task_id=999,
        title="Test Task"
    )

    if success:
        print("✓ Event published")
        print("Waiting for services to process...")
        time.sleep(5)

        # Check audit logs
        try:
            response = requests.get("http://localhost:8003/audit-logs/stats", timeout=5)
            if response.status_code == 200:
                stats = response.json()
                print(f"✓ Audit logs: {stats['total_events']} events recorded")
            else:
                print("✗ Failed to query audit logs")
        except Exception as e:
            print(f"✗ Error querying audit logs: {str(e)}")
    else:
        print("✗ Failed to publish event")

if __name__ == "__main__":
    test_health_checks()
    test_event_flow()
```
