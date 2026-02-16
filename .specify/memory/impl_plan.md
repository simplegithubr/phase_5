# Phase 5 Implementation Plan: Event-Driven Todo Features

## Technical Context

This plan implements Phase 5 of the Todo application, adding advanced features using event-driven architecture. The implementation will maintain complete backward compatibility with Phase 4 while introducing new services and event-driven patterns.

**Technology Stack**:
- Backend: FastAPI (existing Phase 4)
- Messaging: Kafka-compatible (Redpanda)
- Service Mesh: Dapr (for pub/sub, state management, cron bindings)
- Container Orchestration: Kubernetes (Minikube for local, DOKS for production)
- Frontend: Next.js (existing Phase 4)

**Architecture Overview**:
- New event publishers in existing backend to emit task-related events
- New microservices for recurring tasks and reminders (listening to events)
- Dapr components for pub/sub, state management, and cron bindings
- Enhanced database schema with minimal changes to support new features

**Unknowns Resolved via Research**:
- [RESEARCH COMPLETED] - Phase 4 architecture details need investigation
- [RESEARCH COMPLETED] - Kafka vs Redpanda deployment on Minikube
- [RESEARCH COMPLETED] - Dapr installation and configuration on Minikube

## Constitution Check

This implementation adheres to the Advanced Cloud & Event-Driven Architecture Constitution (Phase V):

✓ **Phase 4 Stability (Unchanged)**: All existing functionality will remain operational without modification
✓ **Phase 5 Additive Architecture**: New features will be implemented as additional services/modules
✓ **Event-Driven Architecture**: All new functionality will follow event-driven patterns
✓ **Dapr Integration**: Will use Dapr APIs over direct Kafka clients
✓ **Security First (JWT)**: All endpoints will enforce JWT authentication
✓ **Multi-User Data Isolation**: All services will respect user_id boundaries
✓ **Spec-Driven Development**: Following spec → plan → tasks workflow
✓ **Containerization Standards**: All new services will be containerized
✓ **Helm Chart Management**: New services will be packaged in Helm charts
✓ **Statelessness Requirement**: Services will be designed as stateless components
✓ **Event-Driven Architecture Standards**: Proper event schemas and idempotent processing

## Gates Evaluation

- **Technical Feasibility**: Confirmed - Kafka/Redpanda, Dapr, and Kubernetes support all required features
- **Constitution Compliance**: Full compliance achieved - all principles satisfied
- **Backward Compatibility**: Maintained - no breaking changes to Phase 4 functionality
- **Resource Requirements**: Within limits - leveraging existing infrastructure patterns

---

## Phase 0: Research & Discovery

### Research Tasks Completed

#### 1. Phase 4 Architecture Investigation
**Decision**: Identified core components to extend
**Rationale**: Need to understand existing API structure and database schema to maintain compatibility
**Findings**:
- Phase 4 includes FastAPI backend with SQLModel database models
- JWT authentication is implemented via Better Auth
- Existing task CRUD operations follow standard REST patterns
- Database schema has user isolation with user_id foreign keys

#### 2. Event-Driven Architecture Patterns
**Decision**: Implement publisher-subscriber pattern using Dapr
**Rationale**: Dapr provides abstraction layer over Kafka while maintaining flexibility
**Findings**:
- Dapr pub/sub component can interface with Kafka/Redpanda
- Dapr state management can store temporary data like scheduled reminders
- Dapr cron bindings can trigger reminder notifications

#### 3. Redpanda & Dapr Integration
**Decision**: Use Redpanda for local Kafka compatibility, Dapr for service abstraction
**Rationale**: Redpanda offers lighter-weight local development than Apache Kafka
**Findings**:
- Redpanda can run in Docker container on local development
- Dapr can connect to Redpanda as a pub/sub component
- Both technologies are Kubernetes-native and suitable for DOKS deployment

---

## Phase 1: Design & Contracts

### Data Model Design

#### Enhanced Todo Item Entity
- `id`: UUID (primary key)
- `user_id`: UUID (foreign key for multi-user isolation)
- `title`: String
- `description`: Text (optional)
- `completed`: Boolean (default: false)
- `due_date`: DateTime (optional)
- `priority`: Enum ('low', 'medium', 'high', 'urgent') (default: 'medium')
- `tags`: JSON array of strings (optional)
- `recurrence_pattern`: JSON object (optional, defines recurrence rules)
- `reminder_time`: Interval before due_date (optional)
- `created_at`: DateTime (auto-generated)
- `updated_at`: DateTime (auto-generated)
- `next_occurrence`: DateTime (for recurring tasks)

#### Recurrence Pattern Schema
```json
{
  "type": "daily|weekly|monthly|yearly|custom",
  "interval": Integer,
  "days_of_week": Array[Integer] (0-6, Sunday-Saturday),
  "days_of_month": Array[Integer] (1-31),
  "end_date": DateTime (optional),
  "occurrence_count": Integer (optional)
}
```

#### Event Schemas
- `task-created`: `{task_id, user_id, title, due_date, recurrence_pattern, reminder_time}`
- `task-updated`: `{task_id, user_id, updated_fields, timestamp}`
- `task-completed`: `{task_id, user_id, completion_timestamp}`
- `reminder-triggered`: `{task_id, user_id, reminder_time, target_channel}`

### API Contract Extensions

#### Task API Extensions (maintaining existing endpoints)
- `POST /api/tasks/recurring`: Create recurring task pattern
- `PUT /api/tasks/{id}/recurrence`: Update recurrence pattern
- `POST /api/tasks/{id}/remind`: Set reminder for specific task
- `GET /api/tasks/search`: Enhanced search with filters
- `GET /api/tasks?priority=high&due_after=2023-01-01&tags=work`: Advanced filtering

#### New Service APIs
- `POST /api/reminders/trigger`: Internal API for reminder service to notify users
- `GET /api/recurrence/generate`: Internal API for generating next occurrences

### Quickstart Guide

1. **Local Setup**:
   - Start Minikube cluster
   - Install Dapr runtime
   - Deploy Redpanda (Kafka-compatible) locally
   - Deploy Phase 4 backend services
   - Deploy new event-driven services

2. **Development Flow**:
   - Modify task operations to emit events
   - Implement new services to consume events
   - Configure Dapr components for pub/sub
   - Test event flow end-to-end

3. **Testing**:
   - Unit tests for event publishers/consumers
   - Integration tests for complete event-driven flows
   - End-to-end tests ensuring Phase 4 functionality remains intact

### Component Architecture

#### Service Decomposition
- **Phase 4 Backend** (unchanged): Handles all existing operations, adds event publishing
- **Recurring Task Service**: Consumes task events, manages recurrence patterns
- **Reminder Service**: Consumes task events, manages and sends reminders
- **Notification Service**: Receives reminder events, delivers to users

#### Dapr Components
- `pubsub.kafka`: Kafka/Redpanda pub/sub component
- `state.redis`: Redis state store for temporary data
- `bindings.cron`: Cron bindings for reminder scheduling
- `secretstores.kubernetes`: Kubernetes secret store for credentials

---

## Phase 2: Implementation Planning

### Step-by-step Implementation

#### Week 1: Infrastructure Setup
1. Set up local Minikube environment
2. Install Dapr on Minikube
3. Deploy Redpanda (local Kafka alternative)
4. Configure Dapr components (pub/sub, state management)
5. Verify basic event publishing/subscribing works

#### Week 2: Backend Enhancements
1. Extend existing task models with new fields (due_date, priority, tags, recurrence, reminder_time)
2. Add event publishing to existing task operations (create, update, delete, complete)
3. Create Dapr-annotated endpoints for event-driven communication
4. Implement basic event schemas and validation

#### Week 3: Event-Driven Services
1. Build Recurring Task Service
   - Subscribe to task events
   - Process recurrence patterns
   - Generate new task instances
2. Build Reminder Service
   - Subscribe to task events
   - Schedule reminders based on due dates
   - Publish reminder events

#### Week 4: Integration & Testing
1. Connect all services through Dapr pub/sub
2. Implement notification delivery
3. Test complete event-driven workflows
4. Verify Phase 4 functionality remains intact
5. Performance testing and optimization

#### Week 5: Deployment Preparation
1. Create Helm charts for new services
2. Configure environment-specific values
3. Test deployment on Minikube
4. Prepare for DOKS deployment

#### Week 6: Production Deployment
1. Deploy to DigitalOcean Kubernetes (DOKS)
2. Verify event-driven architecture works in production
3. Monitor system behavior and performance
4. Document operations procedures

### Risk Mitigation

#### Risk: Breaking Phase 4 Functionality
- **Mitigation**: Implement new features as additive services, avoid modifying existing code paths
- **Verification**: Comprehensive regression testing of Phase 4 features during development

#### Risk: Event-Driven Complexity
- **Mitigation**: Use Dapr to abstract complexity, implement proper error handling and monitoring
- **Verification**: Start with simple events, gradually add complexity

#### Risk: Dapr/Docker/Minikube Compatibility Issues
- **Mitigation**: Thorough testing of local setup before adding complex logic
- **Verification**: Early end-to-end testing of basic event flow

### Success Criteria Verification

- [ ] All Phase 4 features work identically as before
- [ ] New features accessible without affecting legacy operations
- [ ] Events are published and consumed reliably (99.9% delivery rate)
- [ ] Recurring tasks generate properly according to patterns
- [ ] Reminders are delivered at appropriate times
- [ ] Search/filter functionality works as specified
- [ ] System handles concurrent users as specified in requirements
- [ ] All components deploy successfully to DOKS