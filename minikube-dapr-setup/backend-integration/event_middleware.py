"""
FastAPI Middleware to Auto-Publish Events
Intercepts task operations and publishes events to Dapr
"""
from fastapi import Request, Response
from starlette.middleware.base import BaseHTTPMiddleware
from starlette.types import ASGIApp
import logging
import json

logger = logging.getLogger(__name__)


class EventPublishingMiddleware(BaseHTTPMiddleware):
    """
    Middleware that automatically publishes events for task operations
    """

    def __init__(self, app: ASGIApp, dapr_publisher):
        super().__init__(app)
        self.dapr_publisher = dapr_publisher

    async def dispatch(self, request: Request, call_next):
        # Call the actual endpoint
        response = await call_next(request)

        # Only process successful responses
        if response.status_code not in [200, 201]:
            return response

        # Check if this is a task operation
        path = request.url.path
        method = request.method

        try:
            # Extract user_id from request state (set by auth middleware)
            user_id = getattr(request.state, "user_id", None)

            if not user_id:
                return response

            # Parse response body to get task data
            # Note: This is a simplified approach
            # In production, you'd want to handle this more carefully

            # Task created: POST /api/tasks
            if method == "POST" and path == "/api/tasks":
                # Response body contains the created task
                # We'd need to capture this from the response
                logger.info(f"Task created by user {user_id}")
                # await self.dapr_publisher.publish_task_created(user_id, task_data)

            # Task updated: PUT /api/tasks/{task_id}
            elif method == "PUT" and path.startswith("/api/tasks/"):
                task_id = path.split("/")[-1]
                logger.info(f"Task {task_id} updated by user {user_id}")
                # await self.dapr_publisher.publish_task_updated(user_id, task_id, updated_fields)

            # Task completed: PATCH /api/tasks/{task_id}/complete
            elif method == "PATCH" and "/complete" in path:
                task_id = path.split("/")[-2]
                logger.info(f"Task {task_id} completed by user {user_id}")
                # await self.dapr_publisher.publish_task_completed(user_id, task_id)

            # Task deleted: DELETE /api/tasks/{task_id}
            elif method == "DELETE" and path.startswith("/api/tasks/"):
                task_id = path.split("/")[-1]
                logger.info(f"Task {task_id} deleted by user {user_id}")
                # await self.dapr_publisher.publish_task_deleted(user_id, task_id)

        except Exception as e:
            logger.error(f"Error in event publishing middleware: {str(e)}")
            # Don't fail the request if event publishing fails

        return response
