"""
Notification Service - Consumes task events via Dapr Pub/Sub
Minikube + Dapr deployment
"""
import logging
import json
from datetime import datetime
from typing import Dict, Any
from flask import Flask, request, jsonify
from cloudevents.http import from_http

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

app = Flask(__name__)

# Dapr pub/sub configuration
PUBSUB_NAME = "kafka-pubsub"
TOPIC_NAME = "task-events"


@app.route('/health', methods=['GET'])
def health_check():
    """Health check endpoint"""
    return jsonify({"status": "healthy", "service": "notification-service"}), 200


@app.route('/dapr/subscribe', methods=['GET'])
def subscribe():
    """
    Dapr subscription endpoint - tells Dapr which topics to subscribe to
    """
    subscriptions = [
        {
            "pubsubname": PUBSUB_NAME,
            "topic": TOPIC_NAME,
            "route": "/task-events"
        }
    ]
    logger.info(f"Dapr subscription configured: {subscriptions}")
    return jsonify(subscriptions), 200


@app.route('/task-events', methods=['POST'])
def handle_task_event():
    """
    Handle incoming task events from Kafka via Dapr
    """
    try:
        # Parse CloudEvent
        event = from_http(request.headers, request.get_data())

        # Extract event data
        event_data = json.loads(event.data)
        event_type = event_data.get("event_type")
        user_id = event_data.get("user_id")
        task_id = event_data.get("task_id")

        logger.info(f"📧 Received event: {event_type} for task {task_id}, user {user_id}")

        # Process based on event type
        if event_type == "task.created":
            send_task_created_notification(user_id, task_id, event_data)
        elif event_type == "task.updated":
            send_task_updated_notification(user_id, task_id, event_data)
        elif event_type == "task.completed":
            send_task_completed_notification(user_id, task_id, event_data)
        elif event_type == "reminder.triggered":
            send_reminder_notification(user_id, task_id, event_data)
        else:
            logger.info(f"Ignoring event type: {event_type}")

        # Return success to Dapr
        return jsonify({"status": "SUCCESS"}), 200

    except Exception as e:
        logger.error(f"Error processing event: {str(e)}", exc_info=True)
        # Return DROP to avoid retries for malformed events
        return jsonify({"status": "DROP"}), 200


def send_task_created_notification(user_id: str, task_id: str, event_data: Dict[str, Any]):
    """Send notification when a task is created"""
    title = event_data.get("title", "Untitled")
    logger.info(f"📧 NOTIFICATION: User {user_id} - New task created: '{title}' (ID: {task_id})")
    # TODO: Integrate with email/SMS/push notification service


def send_task_updated_notification(user_id: str, task_id: str, event_data: Dict[str, Any]):
    """Send notification when a task is updated"""
    updated_fields = event_data.get("updated_fields", {})
    logger.info(f"📧 NOTIFICATION: User {user_id} - Task {task_id} updated: {updated_fields}")


def send_task_completed_notification(user_id: str, task_id: str, event_data: Dict[str, Any]):
    """Send notification when a task is completed"""
    completion_time = event_data.get("completion_time")
    logger.info(f"🎉 NOTIFICATION: User {user_id} - Task {task_id} completed at {completion_time}")


def send_reminder_notification(user_id: str, task_id: str, event_data: Dict[str, Any]):
    """Send reminder notification"""
    task_title = event_data.get("task_title", "Task")
    due_date = event_data.get("due_date")
    logger.info(f"⏰ REMINDER: User {user_id} - '{task_title}' is due at {due_date}")


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8001)
