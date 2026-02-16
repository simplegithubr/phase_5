# Phase 5 Data Model Design

## Overview
This document defines the data models for Phase 5 features, focusing on extending the existing Phase 4 schema while maintaining backward compatibility.

## Enhanced Todo Entity

### Core Properties
| Field | Type | Nullable | Default | Description |
|-------|------|----------|---------|-------------|
| id | UUID | No | Generated | Primary key for the task |
| user_id | UUID | No | - | Foreign key linking to user (enforces data isolation) |
| title | String(255) | No | - | Task title/description |
| description | Text | Yes | Null | Extended task description |
| completed | Boolean | No | False | Completion status |
| due_date | DateTime | Yes | Null | Date/time the task is due |
| priority | String(20) | No | "medium" | Priority level: low, medium, high, urgent |
| tags | JSON | Yes | Null | Array of tag strings for categorization |
| recurrence_pattern | JSON | Yes | Null | Recurrence rule definition |
| reminder_time | Interval | Yes | Null | Time before due_date to send reminder |
| created_at | DateTime | No | Now | Timestamp of creation |
| updated_at | DateTime | No | Now | Timestamp of last update |
| next_occurrence | DateTime | Yes | Null | For recurring tasks - when next instance occurs |

### Recurrence Pattern Schema
The `recurrence_pattern` field contains a JSON object with the following structure:

```json
{
  "type": "daily|weekly|monthly|yearly|custom",
  "interval": 1,
  "days_of_week": [0, 1, 2, 3, 4], // 0=Sunday, 1=Monday, etc.
  "days_of_month": [1, 15], // Days of month for monthly recurrences
  "end_date": "2023-12-31T23:59:59Z", // Optional end date
  "occurrence_count": 10, // Optional max occurrence count
  "exceptions": ["2023-10-15T00:00:00Z"] // Dates to skip
}
```

### Priority Levels
Valid values for the `priority` field:
- "low" - Minimal urgency
- "medium" - Normal priority (default)
- "high" - Important tasks requiring attention
- "urgent" - Immediate attention required

## Event Schemas

### Task Created Event
```json
{
  "event_type": "task.created",
  "task_id": "uuid",
  "user_id": "uuid",
  "title": "string",
  "due_date": "datetime",
  "priority": "string",
  "tags": ["string"],
  "recurrence_pattern": {},
  "reminder_time": "interval",
  "timestamp": "datetime"
}
```

### Task Updated Event
```json
{
  "event_type": "task.updated",
  "task_id": "uuid",
  "user_id": "uuid",
  "updated_fields": {
    "due_date": "new_value",
    "priority": "new_value"
  },
  "timestamp": "datetime"
}
```

### Task Completed Event
```json
{
  "event_type": "task.completed",
  "task_id": "uuid",
  "user_id": "uuid",
  "completion_time": "datetime",
  "timestamp": "datetime"
}
```

### Reminder Triggered Event
```json
{
  "event_type": "reminder.triggered",
  "task_id": "uuid",
  "user_id": "uuid",
  "task_title": "string",
  "due_date": "datetime",
  "reminder_time": "interval",
  "target_channel": "email|push|sms",
  "timestamp": "datetime"
}
```

### Recurring Task Generated Event
```json
{
  "event_type": "recurring_task.generated",
  "original_task_id": "uuid",
  "new_task_id": "uuid",
  "user_id": "uuid",
  "parent_recurrence_id": "uuid",
  "occurrence_number": 1,
  "scheduled_date": "datetime",
  "timestamp": "datetime"
}
```

## Database Migration Strategy

### Phase 4 Compatibility
- Add new nullable columns to existing `todos` table
- Maintain all existing column definitions unchanged
- Add appropriate indexes for new query patterns
- Preserve existing foreign key relationships

### New Tables (if needed)
If recurrence patterns become complex, we may create separate tables:

#### recurrence_rules
| Field | Type | Nullable | Description |
|-------|------|----------|-------------|
| id | UUID | No | Primary key |
| todo_id | UUID | No | Foreign key to todos table |
| user_id | UUID | No | Owner of the recurrence rule |
| pattern_data | JSON | No | The recurrence pattern object |
| next_scheduled | DateTime | No | When next occurrence should be created |
| active | Boolean | No | Whether the rule is currently active |

#### scheduled_reminders
| Field | Type | Nullable | Description |
|-------|------|----------|-------------|
| id | UUID | No | Primary key |
| task_id | UUID | No | Foreign key to todos table |
| user_id | UUID | No | Owner of the reminder |
| scheduled_time | DateTime | No | When the reminder should be sent |
| sent | Boolean | No | Whether the reminder has been sent |
| channel | String | No | Method of delivery (email, push, etc.) |

## Validation Rules

### Business Logic Constraints
1. If `recurrence_pattern` is set, `due_date` must also be set
2. `reminder_time` must be before `due_date` when both are present
3. `priority` must be one of the allowed values
4. `tags` array must not exceed 10 items
5. Recurrence patterns must define either an end condition or a finite occurrence count

### Data Integrity
1. All user-modifiable fields are validated against malicious input
2. Foreign key constraints ensure data consistency
3. Timestamps are automatically managed by the application layer
4. JSON fields are validated against schema before storage