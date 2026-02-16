"""Task CRUD API endpoints"""
from datetime import datetime, timezone, timedelta
from typing import List, Optional

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
import httpx
import isodate

from ...db import get_session
from ...api.dependencies import get_current_user
from ...models.task import Task, TaskCreate, TaskRead, TaskUpdate
from ...services.task_service import TaskService

router = APIRouter(prefix="/tasks", tags=["Tasks"])
task_service = TaskService()


@router.get("", response_model=List[TaskRead])
async def get_tasks(
    user_id: str = Depends(get_current_user),
    session: AsyncSession = Depends(get_session),
    priority: Optional[str] = Query(None, description="Filter by priority (high/medium/low/urgent)"),
    tag: Optional[str] = Query(None, description="Filter by tag"),
    search: Optional[str] = Query(None, description="Search in title and description"),
    sort: Optional[str] = Query(None, description="Sort by field (due_date/priority/created_at)"),
    is_complete: Optional[bool] = Query(None, description="Filter by completion status"),
) -> List[TaskRead]:
    """Get all tasks belonging to authenticated user with optional filters

    Args:
        user_id: ID of authenticated user from JWT
        session: Database session
        priority: Filter by priority level
        tag: Filter by tag
        search: Search text in title/description
        sort: Sort by field
        is_complete: Filter by completion status

    Returns:
        List[TaskRead]: List of user's tasks

    Raises:
        HTTPException: 404 if user has no tasks
    """
    try:
        return await task_service.get_user_tasks(
            session, user_id, priority, tag, search, sort, is_complete
        )
    except ValueError as e:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=str(e),
        )


@router.post("", response_model=TaskRead, status_code=status.HTTP_201_CREATED)
async def create_task(
    task_data: TaskCreate,
    user_id: str = Depends(get_current_user),
    session: AsyncSession = Depends(get_session),
) -> TaskRead:
    """Create a new task for authenticated user

    Args:
        task_data: Task data from request body
        user_id: ID of authenticated user from JWT
        session: Database session

    Returns:
        TaskRead: Created task

    Raises:
        HTTPException: 400 if title is empty or too long
    """
    try:
        return await task_service.create_task(session, task_data, user_id)
    except ValueError as e:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=str(e),
        )


@router.get("/{task_id}", response_model=TaskRead)
async def get_task(
    task_id: int,
    user_id: str = Depends(get_current_user),
    session: AsyncSession = Depends(get_session),
) -> TaskRead:
    """Get a specific task by ID

    Args:
        task_id: Task ID
        user_id: ID of authenticated user from JWT
        session: Database session

    Returns:
        TaskRead: Task details

    Raises:
        HTTPException: 404 if task not found
        HTTPException: 403 if task belongs to another user
    """
    result = await session.execute(
        select(Task).where((Task.id == task_id) & (Task.user_id == user_id))
    )
    task = result.scalar_one_or_none()

    if not task:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Task not found",
        )

    if task.user_id != user_id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="You don't have permission to access this task",
        )

    return TaskRead.model_validate(task)


@router.put("/{task_id}", response_model=TaskRead)
async def update_task(
    task_id: int,
    task_data: TaskUpdate,
    user_id: str = Depends(get_current_user),
    session: AsyncSession = Depends(get_session),
) -> TaskRead:
    """Update an existing task

    Args:
        task_id: Task ID
        task_data: Updated task data
        user_id: ID of authenticated user from JWT
        session: Database session

    Returns:
        TaskRead: Updated task

    Raises:
        HTTPException: 404 if task not found
        HTTPException: 403 if task belongs to another user
        HTTPException: 400 if title is empty or too long
    """
    try:
        return await task_service.update_task(session, task_id, task_data, user_id)
    except ValueError as e:
        error_msg = str(e)
        if "not found" in error_msg.lower() or "access denied" in error_msg.lower():
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail=error_msg,
            )
        else:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=error_msg,
            )


@router.patch("/{task_id}/complete", response_model=TaskRead)
async def toggle_task_complete(
    task_id: int,
    user_id: str = Depends(get_current_user),
    session: AsyncSession = Depends(get_session),
) -> TaskRead:
    """Toggle task completion status

    Args:
        task_id: Task ID
        user_id: ID of authenticated user from JWT
        session: Database session

    Returns:
        TaskRead: Updated task with toggled completion status

    Raises:
        HTTPException: 404 if task not found
        HTTPException: 403 if task belongs to another user
    """
    try:
        return await task_service.toggle_task_complete(session, task_id, user_id)
    except ValueError as e:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=str(e),
        )


@router.delete("/{task_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_task(
    task_id: int,
    user_id: str = Depends(get_current_user),
    session: AsyncSession = Depends(get_session),
) -> None:
    """Delete a task

    Args:
        task_id: Task ID
        user_id: ID of authenticated user from JWT
        session: Database session

    Returns:
        None: 204 No Content

    Raises:
        HTTPException: 404 if task not found
        HTTPException: 403 if task belongs to another user
    """
    try:
        await task_service.delete_task(session, task_id, user_id)
        return None
    except ValueError as e:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=str(e),
        )


@router.post("/reminder-cron")
async def process_reminders(
    session: AsyncSession = Depends(get_session),
) -> dict:
    """Process pending reminders (called by Dapr cron binding every 5 minutes)

    This endpoint:
    1. Queries tasks where reminder should be sent (remind_at <= now and reminder_sent = False)
    2. Publishes reminder events to Dapr Pub/Sub
    3. Marks tasks as reminder_sent = True

    Returns:
        dict: Status message with count of reminders processed
    """
    try:
        now = datetime.now(timezone.utc).replace(tzinfo=None)

        # Query tasks that need reminders sent
        # Calculate remind_at as due_date - reminder_time (ISO 8601 duration)
        result = await session.execute(
            select(Task).where(
                (Task.due_date.isnot(None)) &
                (Task.reminder_time.isnot(None)) &
                (Task.reminder_sent == False)
            )
        )
        tasks = result.scalars().all()

        reminders_sent = 0
        for task in tasks:
            # Parse reminder_time (ISO 8601 duration like "PT1H")
            try:
                duration = isodate.parse_duration(task.reminder_time)
                remind_at = task.due_date - duration

                # Check if it's time to send reminder
                if remind_at <= now:
                    # Publish reminder event to Dapr Pub/Sub
                    async with httpx.AsyncClient() as client:
                        await client.post(
                            "http://localhost:3500/v1.0/publish/kafka-pubsub/reminders",
                            json={
                                "user_id": task.user_id,
                                "task_id": str(task.id),
                                "title": task.title,
                                "due_date": task.due_date.isoformat() if task.due_date else None,
                            }
                        )

                    # Mark reminder as sent
                    task.reminder_sent = True
                    reminders_sent += 1
            except Exception as e:
                # Log error but continue processing other tasks
                print(f"Error processing reminder for task {task.id}: {str(e)}")
                continue

        # Commit all changes
        await session.commit()

        return {"status": "ok", "reminders_sent": reminders_sent}

    except Exception as e:
        # Always return 200 OK even on error (Dapr requirement)
        print(f"Error in reminder-cron: {str(e)}")
        return {"status": "error", "message": str(e)}
