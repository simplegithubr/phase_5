"""
Dapr Event Publisher for Backend
Publishes task lifecycle events to Kafka via Dapr Pub/Sub
"""
import logging
import httpx
from datetime import datetime
from typing import Dict, Any, Optional

logger = logging.getLogger(__name__)


class DaprEventPublisher:
    """Publishes events to Kafka via Dapr Pub/Sub API"""

    def __init__(self, dapr_http_port: int = 3500):
        self.dapr_http_port = dapr_http_port
        self.pubsub_name = "kafka-pubsub"
        self.task_events_topic = "task-events"
        self.task_updates_topic = "task-updates"
        self.base_url = f"http://localhost:{dapr_http_port}"
        self.client = httpx.AsyncClient(timeout=5.0)

    async def close(self):
        """Close HTTP client"""
        await self.client.aclose()

    async def _publish(self, topic: str, event_data: Dict[str, Any]) -> bool:
        """
        Publish event to Dapr pub/sub

        Args:
            topic: Topic name (task-events or task-updates)
            event_data: Event payload

        Returns:
            bool: True if published successfully
        """
        try:
            publish_url = f"{self.base_url}/v1.0/publish/{self.pubsub_name}/{topic}"

            response = await self.client.post(publish_url, json=event_data)

            if response.status_code in [200, 204]:
                logger.info(f"✓ Published {event_data.get('event_type')} to {topic}")
                return True
            else:
                logger.error(f"✗ Failed to publish to {topic}: {response.status_code} - {response.text}")
                return False

        except Exception as e:
            logger.error(f"✗ Error publishing to {topic}: {str(e)}")
            return False

    async def publish_task_created(self, user_id: str, task_data: Dict[str, Any]) -> bool:
        """Publish task.created event"""
        event = {
            "event_type": "task.created",
            "user_id": user_id,
            "task_id": str(task_data.get("id")),
            "title": task_data.get("title"),
            "description": task_data.get("description"),
            "priority": task_data.get("priority"),
            "due_date": task_data.get("due_date"),
            "tags": task_data.get("tags", []),
            "timestamp": datetime.utcnow().isoformat() + "Z"
        }

        # Publish to both topics
        await self._publish(self.task_events_topic, event)
        await self._publish(self.task_updates_topic, event)
        return True

    async def publish_task_updated(self, user_id: str, task_id: int, updated_fields: Dict[str, Any]) -> bool:
        """Publish task.updated event"""
        event = {
            "event_type": "task.updated",
            "user_id": user_id,
            "task_id": str(task_id),
            "updated_fields": updated_fields,
            "timestamp": datetime.utcnow().isoformat() + "Z"
        }

        await self._publish(self.task_events_topic, event)
        await self._publish(self.task_updates_topic, event)
        return True

    async def publish_task_completed(self, user_id: str, task_id: int) -> bool:
        """Publish task.completed event"""
        event = {
            "event_type": "task.completed",
            "user_id": user_id,
            "task_id": str(task_id),
            "completion_time": datetime.utcnow().isoformat() + "Z",
            "timestamp": datetime.utcnow().isoformat() + "Z"
        }

        await self._publish(self.task_events_topic, event)
        await self._publish(self.task_updates_topic, event)
        return True

    async def publish_task_deleted(self, user_id: str, task_id: int) -> bool:
        """Publish task.deleted event"""
        event = {
            "event_type": "task.deleted",
            "user_id": user_id,
            "task_id": str(task_id),
            "timestamp": datetime.utcnow().isoformat() + "Z"
        }

        await self._publish(self.task_events_topic, event)
        await self._publish(self.task_updates_topic, event)
        return True


# Global instance
dapr_publisher = DaprEventPublisher()
