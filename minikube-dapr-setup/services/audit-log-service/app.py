"""
Audit Log Service - Logs all task events for compliance and history
Uses Dapr Pub/Sub and State Store (Postgres)
Minikube + Dapr deployment
"""
import logging
import json
from datetime import datetime
from typing import Dict, Any, List
from flask import Flask, request, jsonify
from cloudevents.http import from_http
import requests

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

app = Flask(__name__)

# Dapr configuration
DAPR_HTTP_PORT = 3500
PUBSUB_NAME = "kafka-pubsub"
TOPIC_NAME = "task-events"
STATE_STORE_NAME = "statestore"

# In-memory cache for quick stats
audit_cache = []


@app.route('/health', methods=['GET'])
def health_check():
    """Health check endpoint"""
    return jsonify({"status": "healthy", "service": "audit-log-service"}), 200


@app.route('/dapr/subscribe', methods=['GET'])
def subscribe():
    """Dapr subscription endpoint - subscribe to ALL task events"""
    subscriptions = [
        {
            "pubsubname": PUBSUB_NAME,
            "topic": TOPIC_NAME,
            "route": "/audit-event"
        }
    ]
    logger.info(f"Dapr subscription configured: {subscriptions}")
    return jsonify(subscriptions), 200


@app.route('/audit-event', methods=['POST'])
def handle_audit_event():
    """Handle ALL task events and store them in audit log"""
    try:
        # Parse CloudEvent
        event = from_http(request.headers, request.get_data())
        event_data = json.loads(event.data)

        event_type = event_data.get("event_type")
        user_id = event_data.get("user_id")
        task_id = event_data.get("task_id", "N/A")
        timestamp = event_data.get("timestamp", datetime.utcnow().isoformat())

        # Create audit log entry
        audit_entry = {
            "timestamp": timestamp,
            "event_id": event.get_id(),
            "event_type": event_type,
            "user_id": user_id,
            "task_id": task_id,
            "action": map_event_to_action(event_type),
            "details": event_data,
            "source": event.get_source()
        }

        # Store audit log in Dapr state store
        store_audit_log(audit_entry)

        # Add to in-memory cache
        audit_cache.append(audit_entry)

        logger.info(f"📝 AUDIT LOG: {audit_entry['action']} - User: {user_id}, Task: {task_id}, Type: {event_type}")

        return jsonify({"status": "SUCCESS"}), 200

    except Exception as e:
        logger.error(f"Error processing audit event: {str(e)}", exc_info=True)
        return jsonify({"status": "RETRY"}), 200


def store_audit_log(entry: Dict[str, Any]):
    """Store audit log entry in Dapr state store (Postgres)"""
    try:
        # Generate unique key for this audit entry
        key = f"audit-{entry['event_id']}-{entry['timestamp']}"

        # Store in Dapr state store
        state_url = f"http://localhost:{DAPR_HTTP_PORT}/v1.0/state/{STATE_STORE_NAME}"

        state_data = [{
            "key": key,
            "value": entry
        }]

        response = requests.post(state_url, json=state_data)

        if response.status_code in [200, 201, 204]:
            logger.debug(f"Audit log stored: {key}")
        else:
            logger.error(f"Failed to store audit log: {response.text}")

    except Exception as e:
        logger.error(f"Error storing audit log: {str(e)}")


def map_event_to_action(event_type: str) -> str:
    """Map event type to human-readable action"""
    action_map = {
        "task.created": "TASK_CREATED",
        "task.updated": "TASK_UPDATED",
        "task.completed": "TASK_COMPLETED",
        "task.deleted": "TASK_DELETED",
        "reminder.triggered": "REMINDER_SENT",
        "recurring_task.generated": "RECURRING_TASK_CREATED"
    }
    return action_map.get(event_type, "UNKNOWN_ACTION")


@app.route('/audit-logs', methods=['GET'])
def get_audit_logs():
    """Retrieve audit logs from cache (for quick access)"""
    user_id = request.args.get('user_id')
    limit = int(request.args.get('limit', 100))

    filtered_logs = audit_cache

    if user_id:
        filtered_logs = [log for log in audit_cache if log.get("user_id") == user_id]

    return jsonify({
        "total": len(filtered_logs),
        "logs": filtered_logs[-limit:]
    }), 200


@app.route('/audit-logs/stats', methods=['GET'])
def get_audit_stats():
    """Get audit log statistics"""
    if not audit_cache:
        return jsonify({"total_events": 0, "events_by_type": {}}), 200

    events_by_type = {}
    for log in audit_cache:
        event_type = log.get("event_type", "unknown")
        events_by_type[event_type] = events_by_type.get(event_type, 0) + 1

    return jsonify({
        "total_events": len(audit_cache),
        "events_by_type": events_by_type,
        "unique_users": len(set(log.get("user_id") for log in audit_cache))
    }), 200


@app.route('/audit-logs/query', methods=['POST'])
def query_audit_logs():
    """Query audit logs from Dapr state store"""
    try:
        # This would query the state store for specific audit logs
        # For now, return cached data
        return get_audit_logs()
    except Exception as e:
        logger.error(f"Error querying audit logs: {str(e)}")
        return jsonify({"error": str(e)}), 500


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8003)
