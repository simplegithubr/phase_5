# Phase 5 Research Findings

## Overview
This document captures research findings for implementing Phase 5 event-driven features while maintaining Phase 4 compatibility.

## Phase 4 Architecture Analysis

### Backend Structure
- FastAPI application with SQLModel ORM
- JWT authentication via Better Auth
- Database models located in `backend/src/models/`
- API routes in `backend/src/api/`
- Task operations follow standard CRUD patterns
- User data isolation enforced through user_id foreign keys

### Database Schema
- Core table: `todos` with columns for basic task properties
- User association via `user_id` foreign key
- Indexes on frequently queried columns
- All queries include user_id WHERE clauses for data isolation

### API Endpoints
- `GET /api/tasks` - List user tasks
- `POST /api/tasks` - Create new task
- `GET /api/tasks/{id}` - Get specific task
- `PUT /api/tasks/{id}` - Update task
- `DELETE /api/tasks/{id}` - Delete task
- All endpoints enforce JWT authentication and user ownership

## Event-Driven Architecture Options

### Kafka vs Redpanda
- **Kafka**: Traditional enterprise streaming platform, heavy resource usage
- **Redpanda**: Lightweight Kafka API-compatible broker, better for local development
- **Decision**: Use Redpanda for local development, migrate to cloud Kafka in production
- **Rationale**: Redpanda provides same API with reduced resource footprint

### Dapr Integration Benefits
- Abstracts underlying messaging infrastructure
- Provides consistent APIs regardless of message broker
- Handles service-to-service communication patterns
- Manages state, secrets, and bindings consistently
- Enables microservice architecture without tight coupling

## Technology Implementation Plan

### Dapr Components Needed
1. **pubsub** - For event publishing/subscribing between services
2. **state management** - For temporary state like scheduled reminders
3. **bindings** - For cron jobs to trigger reminders
4. **secret management** - For secure credential handling

### New Database Considerations
- Add nullable columns to existing todos table for new features
- Create separate tables for recurrence patterns and reminder schedules if needed
- Maintain backward compatibility with existing data structures
- Add appropriate indexes for new query patterns (due dates, priorities, tags)

## Deployment Architecture

### Local Development (Minikube)
- Dapr runtime installed in Kubernetes cluster
- Redpanda deployed as Kafka-compatible message broker
- All services containerized and deployed via Helm
- Port forwarding for local development access

### Production (DigitalOcean Kubernetes)
- Similar architecture to local with production-grade configurations
- Managed Kafka or Redpanda Cloud for message brokering
- Production-level security and resource allocations
- Monitoring and logging integration

## Integration Points

### Phase 4 Extension Points
- Modify existing task creation/update endpoints to emit events
- Add new API endpoints for advanced features (with backward compatibility)
- Introduce event publishers without changing core business logic
- Maintain existing authentication and authorization patterns

### New Service Specifications
- Recurring Task Service: Processes recurrence patterns and creates new tasks
- Reminder Service: Tracks upcoming due dates and triggers notifications
- Notification Service: Delivers reminders via appropriate channels