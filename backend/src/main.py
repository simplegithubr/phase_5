
"""FastAPI application entry point"""
from contextlib import asynccontextmanager
import os
import logging
from dotenv import load_dotenv


from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.middleware.trustedhost import TrustedHostMiddleware
from sqlmodel import SQLModel

from .db import engine, settings
from .api.routes.tasks import router as tasks_router
from .api.routes.auth import router as auth_router
from .api.routes.chat import router as chat_router
load_dotenv()

# Configure logging
logging.basicConfig(level=logging.INFO)





def validate_environment():
    required_vars = ["JWT_SECRET"]

    if os.getenv("USE_AI_SERVICES", "true").lower() == "true":
        required_vars.append("OPENROUTER_API_KEY")

    missing_vars = [var for var in required_vars if not os.getenv(var)]

    if missing_vars:
        raise Exception(f"Missing required environment variables: {', '.join(missing_vars)}")



# Create FastAPI app
app = FastAPI(
    title="Todo API",
    description="FastAPI backend for Todo Full-Stack Application",
    version="0.1.0",
    docs_url="/docs",
    redoc_url="/redoc",
    swagger_ui_parameters={"docExpansion": "none"} if os.getenv("ENVIRONMENT") == "production" else None
)

# Add security headers via middleware (disabled in containerized environments)
if os.getenv("ENVIRONMENT") == "production" and not os.getenv("KUBERNETES_SERVICE_HOST"):
    app.add_middleware(
        TrustedHostMiddleware,
        allowed_hosts=os.getenv("ALLOWED_HOSTS", "localhost,127.0.0.1").split(",")
    )

# Configure CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=os.getenv("CORS_ORIGINS", "http://localhost:3000,http://localhost:3001").split(","),
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
    expose_headers=["Access-Control-Allow-Origin", "Authorization"]
)


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Application lifespan manager - creates DB tables and validates env"""
    validate_environment()
    async with engine.begin() as conn:
        await conn.run_sync(SQLModel.metadata.create_all)
    yield
    await engine.dispose()


app.router.lifespan_context = lifespan

# Include routers
app.include_router(auth_router, prefix="/api", tags=["Authentication"])
app.include_router(tasks_router, prefix="/api", tags=["Tasks"])
app.include_router(chat_router, tags=["Chat"])  # No prefix needed as chat endpoints already have /api in their definition


@app.get("/")
async def root():
    """Root endpoint"""
    return {"message": "Todo API - Task CRUD functionality", "version": "0.1.0"}


@app.get("/health")
async def health():
    """Health check endpoint"""
    return {"status": "healthy"}


@app.post("/reminder-cron")
async def reminder_cron():
    """Dapr cron binding endpoint - checks for tasks needing reminders"""
    from datetime import datetime, timezone, timedelta
    from sqlalchemy import select, and_
    from .models.task import Task
    from .services.kafka_publisher import kafka_publisher
    from .db import get_session

    logger = logging.getLogger(__name__)
    logger.info("Reminder cron job triggered")

    try:
        # Get database session
        async for session in get_session():
            # Query tasks that need reminders:
            # - due_date is within next 24 hours
            # - reminder not yet sent
            # - task not completed
            now = datetime.now(timezone.utc).replace(tzinfo=None)
            reminder_window = now + timedelta(hours=24)

            query = select(Task).where(
                and_(
                    Task.due_date.isnot(None),
                    Task.due_date <= reminder_window,
                    Task.due_date > now,
                    Task.reminder_sent == False,
                    Task.is_complete == False
                )
            )

            result = await session.execute(query)
            tasks_needing_reminders = result.scalars().all()

            logger.info(f"Found {len(tasks_needing_reminders)} tasks needing reminders")

            # Publish reminder events for each task
            for task in tasks_needing_reminders:
                try:
                    await kafka_publisher.publish_reminder_scheduled(
                        user_id=task.user_id,
                        task_id=str(task.id),
                        due_date=task.due_date,
                        reminder_time=task.reminder_time
                    )

                    # Mark reminder as sent
                    task.reminder_sent = True
                    session.add(task)

                    logger.info(f"Sent reminder for task {task.id}: {task.title}")
                except Exception as e:
                    logger.error(f"Failed to send reminder for task {task.id}: {str(e)}")

            # Commit all updates
            await session.commit()

            return {
                "status": "success",
                "reminders_sent": len(tasks_needing_reminders),
                "timestamp": now.isoformat()
            }

    except Exception as e:
        logger.error(f"Error in reminder cron job: {str(e)}")
        return {
            "status": "error",
            "error": str(e),
            "timestamp": datetime.now(timezone.utc).isoformat()
        }
