"""
Updated Recurring Task Service with Dapr Service Invocation
Creates next recurring task by calling backend via Dapr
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
BACKEND_APP_ID = "backend"  # Dapr app-id of backend service


@app.route('/health', methods=['GET'])
def health_check():
    """Health check endpoint"""
    return jsonify({"status": "healthy", "service": "recurring-task-service"}), 200


@app.route('/dapr/subscribe', methods=['GET'])
def subscribe():
    """Dapr subscription endpoint"""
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
    """Handle task.completed events"""
    try:
        # Parse CloudEvent
        event = from_http(request.headers, request.get_data())
        event_data = json.loads(event.data)
        event_type = event_data.get("event_type")

        # Only process task.completed events
        if event_type != "task.completed":
            return jsonify({"status": "SUCCESS"}), 200

        user_id = event_data.get("user_id")
        task_id = event_data.get("task_id")

        logger.info(f"🔄 Processing task.completed for task {task_id}, user {user_id}")

        # Get task details from state store or backend
        task_details = get_task_details(user_id, task_id)

        if task_details and task_details.get("recurrence_pattern"):
            create_next_recurring_task(user_id, task_details)
        else:
            logger.info(f"Task {task_id} has no recurrence pattern, skipping")

        return jsonify({"status": "SUCCESS"}), 200

    except Exception as e:
        logger.error(f"Error processing event: {str(e)}", exc_info=True)
        return jsonify({"status": "RETRY"}), 200


def get_task_details(user_id: str, task_id: str) -> Optional[Dict[str, Any]]:
    """
    Get task details from Dapr state store or backend via service invocation
    """
    try:
        # Try state store first (cached)
        state_url = f"http://localhost:{DAPR_HTTP_PORT}/v1.0/state/{STATE_STORE_NAME}/task-{task_id}"
        response = requests.get(state_url, timeout=5)

        if response.status_code == 200 and response.text:
            logger.info(f"Task {task_id} found in state store")
            return response.json()

        # If not in cache, call backend via Dapr service invocation
        logger.info(f"Fetching task {task_id} from backend via Dapr")
        invoke_url = f"http://localhost:{DAPR_HTTP_PORT}/v1.0/invoke/{BACKEND_APP_ID}/method/api/tasks/{task_id}"

        # TODO: Add service-to-service authentication token
        response = requests.get(invoke_url, timeout=5)

        if response.status_code == 200:
            task_data = response.json()

            # Cache in state store for future use
            save_to_state_store(f"task-{task_id}", task_data)

            return task_data
        else:
            logger.error(f"Failed to fetch task from backend: {response.status_code}")
            return None

    except Exception as e:
        logger.error(f"Error fetching task details: {str(e)}")
        return None


def create_next_recurring_task(user_id: str, task_details: Dict[str, Any]):
    """
    Create next recurring task via Dapr service invocation
    """
    try:
        recurrence_pattern = task_details.get("recurrence_pattern", {})
        frequency = recurrence_pattern.get("frequency")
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
            "tags": task_details.get("tags", []),
            "recurrence_pattern": recurrence_pattern
        }

        logger.info(f"🔄 Creating next recurring task for user {user_id}: {new_task_data['title']}")

        # Call backend API via Dapr service invocation
        invoke_url = f"http://localhost:{DAPR_HTTP_PORT}/v1.0/invoke/{BACKEND_APP_ID}/method/api/tasks"

        # TODO: Add service-to-service authentication token
        headers = {
            "Content-Type": "application/json",
            # "Authorization": f"Bearer {get_service_token()}"
        }

        response = requests.post(invoke_url, json=new_task_data, headers=headers, timeout=10)

        if response.status_code in [200, 201]:
            created_task = response.json()
            logger.info(f"✅ Next recurring task created: {created_task.get('id')}")

            # Cache the new task in state store
            save_to_state_store(f"task-{created_task.get('id')}", created_task)
        else:
            logger.error(f"Failed to create recurring task: {response.status_code} - {response.text}")

    except Exception as e:
        logger.error(f"Error creating recurring task: {str(e)}", exc_info=True)


def calculate_next_due_date(current_due_date: str, frequency: str, interval: int) -> datetime:
    """Calculate next due date based on recurrence pattern"""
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


def save_to_state_store(key: str, value: Dict[str, Any]):
    """Save data to Dapr state store"""
    try:
        state_url = f"http://localhost:{DAPR_HTTP_PORT}/v1.0/state/{STATE_STORE_NAME}"
        state_data = [{
            "key": key,
            "value": value
        }]
        response = requests.post(state_url, json=state_data, timeout=5)

        if response.status_code in [200, 201, 204]:
            logger.debug(f"Saved to state store: {key}")
        else:
            logger.error(f"Failed to save to state store: {response.text}")

    except Exception as e:
        logger.error(f"Error saving to state store: {str(e)}")


@app.route('/cron', methods=['POST'])
def handle_cron():
    """Handle cron trigger"""
    try:
        logger.info("⏰ Cron triggered - checking for recurring tasks")
        # TODO: Implement periodic check for tasks that need to be created
        return jsonify({"status": "SUCCESS"}), 200
    except Exception as e:
        logger.error(f"Error in cron handler: {str(e)}", exc_info=True)
        return jsonify({"status": "ERROR"}), 500


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8002)
