"""
Recurring Task Service - Creates next task when recurring task is completed
Uses Dapr Pub/Sub and Cron binding
Minikube + Dapr deployment
"""
import logging
import json
import requests
from datetime import datetime, timedelta
from typing import Dict, Any, Optional
from flask import Flask, request, jsonify
from cloudevents.http import from_http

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


@app.route('/health', methods=['GET'])
def health_check():
    """Health check endpoint"""
    return jsonify({"status": "healthy", "service": "recurring-task-service"}), 200


@app.route('/dapr/subscribe', methods=['GET'])
def subscribe():
    """Dapr subscription endpoint - subscribe to task.completed events"""
    subscriptions = [
        {
            "pubsubname": PUBSUB_NAME,
            "topic": TOPIC_NAME,
            "route": "/task-completed"
        }
    ]
    logger.info(f"Dapr subscription configured: {subscriptions}")
    return jsonify(subscriptions), 200


@app.route('/task-completed', methods=['POST'])
def handle_task_completed():
    """Handle task.completed events and create next recurring task if needed"""
    try:
        # Parse CloudEvent
        event = from_http(request.headers, request.get_data())
        event_data = json.loads(event.data)
        event_type = event_data.get("event_type")

        # Only process task.completed events
        if event_type != "task.completed":
            logger.debug(f"Ignoring event type: {event_type}")
            return jsonify({"status": "SUCCESS"}), 200

        user_id = event_data.get("user_id")
        task_id = event_data.get("task_id")

        logger.info(f"🔄 Processing task.completed for task {task_id}, user {user_id}")

        # Check if this task has a recurrence pattern
        task_details = get_task_details(user_id, task_id)

        if task_details and task_details.get("recurrence_pattern"):
            create_next_recurring_task(user_id, task_details)
        else:
            logger.info(f"Task {task_id} has no recurrence pattern, skipping")

        return jsonify({"status": "SUCCESS"}), 200

    except Exception as e:
        logger.error(f"Error processing event: {str(e)}", exc_info=True)
        return jsonify({"status": "RETRY"}), 200


@app.route('/cron', methods=['POST'])
def handle_cron():
    """Handle cron trigger to check for recurring tasks"""
    try:
        logger.info("⏰ Cron triggered - checking for recurring tasks")
        # TODO: Implement logic to check for tasks that need to be created
        return jsonify({"status": "SUCCESS"}), 200
    except Exception as e:
        logger.error(f"Error in cron handler: {str(e)}", exc_info=True)
        return jsonify({"status": "ERROR"}), 500


def get_task_details(user_id: str, task_id: str) -> Optional[Dict[str, Any]]:
    """Fetch task details from Dapr state store or backend API"""
    try:
        # Try to get from Dapr state store first
        state_url = f"http://localhost:{DAPR_HTTP_PORT}/v1.0/state/{STATE_STORE_NAME}/task-{task_id}"
        response = requests.get(state_url)

        if response.status_code == 200 and response.text:
            return response.json()

        # If not in state store, could call backend API via Dapr service invocation
        logger.info(f"Task {task_id} not found in state store")
        return None

    except Exception as e:
        logger.error(f"Error fetching task details: {str(e)}")
        return None


def create_next_recurring_task(user_id: str, task_details: Dict[str, Any]):
    """Create the next task in the recurrence series"""
    try:
        recurrence_pattern = task_details.get("recurrence_pattern", {})
        frequency = recurrence_pattern.get("frequency")  # daily, weekly, monthly
        interval = recurrence_pattern.get("interval", 1)

        # Calculate next due date
        original_due_date = task_details.get("due_date")
        if not original_due_date:
            logger.warning("No due date found, cannot create recurring task")
            return

        next_due_date = calculate_next_due_date(original_due_date, frequency, interval)

        # Prepare new task data
        new_task_data = {
            "title": task_details.get("title"),
            "description": task_details.get("description"),
            "due_date": next_due_date.isoformat(),
            "priority": task_details.get("priority"),
            "tags": task_details.get("tags"),
            "recurrence_pattern": recurrence_pattern,
            "reminder_time": task_details.get("reminder_time")
        }

        logger.info(f"🔄 Creating next recurring task for user {user_id}: {new_task_data['title']}")

        # Publish event to create new task via Dapr pub/sub
        publish_url = f"http://localhost:{DAPR_HTTP_PORT}/v1.0/publish/{PUBSUB_NAME}/{TOPIC_NAME}"

        event_payload = {
            "event_type": "recurring_task.generated",
            "user_id": user_id,
            "timestamp": datetime.utcnow().isoformat(),
            "task_data": new_task_data
        }

        response = requests.post(publish_url, json=event_payload)

        if response.status_code in [200, 204]:
            logger.info(f"✅ Next recurring task event published successfully")
        else:
            logger.error(f"Failed to publish recurring task event: {response.text}")

    except Exception as e:
        logger.error(f"Error creating recurring task: {str(e)}", exc_info=True)


def calculate_next_due_date(current_due_date: str, frequency: str, interval: int) -> datetime:
    """Calculate the next due date based on recurrence pattern"""
    if isinstance(current_due_date, str):
        current_date = datetime.fromisoformat(current_due_date.replace('Z', '+00:00'))
    else:
        current_date = current_due_date

    if frequency == "daily":
        next_date = current_date + timedelta(days=interval)
    elif frequency == "weekly":
        next_date = current_date + timedelta(weeks=interval)
    elif frequency == "monthly":
        next_date = current_date + timedelta(days=30 * interval)
    elif frequency == "yearly":
        next_date = current_date + timedelta(days=365 * interval)
    else:
        next_date = current_date + timedelta(days=interval)

    return next_date


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8002)
