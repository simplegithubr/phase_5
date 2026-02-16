from fastapi import FastAPI, HTTPException
from pydantic import BaseModel
import httpx
import logging
from datetime import datetime

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = FastAPI(title="Phase 5 Backend")

# Dapr sidecar configuration
DAPR_HTTP_PORT = 3500
DAPR_PUBSUB_NAME = "kafka-pubsub"

class Task(BaseModel):
    title: str
    description: str = ""
    user_id: str = "demo-user"

class TaskEvent(BaseModel):
    event_type: str
    task_id: str
    title: str
    description: str
    user_id: str
    timestamp: str

@app.get("/health")
async def health():
    """Health check endpoint"""
    return {"status": "healthy", "service": "backend"}

@app.post("/tasks")
async def create_task(task: Task):
    """
    Create a task and publish event to Kafka via Dapr Pub/Sub
    """
    try:
        # Generate task ID
        task_id = f"task-{datetime.utcnow().timestamp()}"
        
        # Create event payload
        event = TaskEvent(
            event_type="task.created",
            task_id=task_id,
            title=task.title,
            description=task.description,
            user_id=task.user_id,
            timestamp=datetime.utcnow().isoformat()
        )
        
        # Publish to Dapr Pub/Sub (which publishes to Kafka)
        dapr_url = f"http://localhost:{DAPR_HTTP_PORT}/v1.0/publish/{DAPR_PUBSUB_NAME}/task-events"
        
        async with httpx.AsyncClient() as client:
            response = await client.post(
                dapr_url,
                json=event.dict(),
                headers={"Content-Type": "application/json"}
            )
            
            if response.status_code not in [200, 204]:
                logger.error(f"Failed to publish event: {response.text}")
                raise HTTPException(status_code=500, detail="Failed to publish event")
        
        logger.info(f"Published task.created event for task_id={task_id}")
        
        return {
            "task_id": task_id,
            "title": task.title,
            "description": task.description,
            "user_id": task.user_id,
            "status": "created",
            "event_published": True
        }
        
    except httpx.RequestError as e:
        logger.error(f"Error connecting to Dapr: {e}")
        raise HTTPException(status_code=503, detail="Dapr sidecar not available")
    except Exception as e:
        logger.error(f"Unexpected error: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@app.get("/")
async def root():
    return {
        "service": "Phase 5 Backend",
        "version": "1.0.0",
        "dapr_enabled": True
    }
