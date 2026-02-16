# Phase 5 Tasks: Event-Driven Todo Features

## Feature Overview
Implement advanced todo features (recurring tasks, due dates, reminders, priorities, tags) using event-driven architecture with Kafka/Redpanda and Dapr integration while maintaining full Phase 4 backward compatibility.

## Implementation Strategy
Build Phase 5 incrementally by starting with core event-driven infrastructure and then adding each advanced feature as independent services that consume events. Prioritize user story completion in order of impact: recurring tasks, reminders, priority/tags, and search functionality.

**MVP Scope**: Core event-driven infrastructure with recurring tasks (User Story 1) forms the foundation for other features.

## Dependencies
- User Story 2 (Reminders) depends on User Story 1 (Events) - reminder service needs event infrastructure
- User Story 3 (Search) depends on User Story 1 (Enhanced Models) - search needs extended data models
- User Story 4 (Priority) integrates with User Story 1 (Models) - priority is a property of tasks

## Parallel Execution Opportunities
- [Story 1] Backend model extensions and event publishing can run parallel to [Story 2] reminder service development
- [Story 1] Recurring task service and [Story 2] reminder service can develop in parallel after event infrastructure is ready
- [Story 3] Search implementation and [Story 4] priority/tag features can develop in parallel after models are extended

---

## Phase 1: Setup

### Goal
Initialize development environment and core infrastructure for event-driven architecture.

### Tasks
- [X] T001 Create project structure with k8s/dapr-components directory
- [ ] T002 [P] Set up local Minikube environment with sufficient resources
- [ ] T003 [P] Install Dapr runtime on Minikube
- [ ] T004 [P] Deploy Redpanda (Kafka-compatible) locally for development
- [ ] T005 [P] Configure Dapr pub/sub component for Kafka integration
- [ ] T006 [P] Verify basic Dapr functionality with hello-world test
- [ ] T007 [P] Set up Dockerfiles for new event-driven services

---

## Phase 2: Foundational Infrastructure

### Goal
Prepare the Phase 4 backend to emit events and establish the core event-driven architecture.

### Tasks
- [X] T008 Extend existing Todo model with new fields (due_date, priority, tags, recurrence, reminder_time)
- [ ] T009 Create event schemas for task operations (task-created, task-updated, task-completed, recurring-generated, reminder-triggered)
- [ ] T010 Add Dapr annotations to backend for event publishing
- [ ] T011 Implement event publishing middleware in FastAPI backend
- [ ] T012 [P] Create Dapr component configuration for pub/sub with Redpanda
- [ ] T013 [P] Set up event validation functions for proper schema enforcement
- [ ] T014 [P] Update database migration scripts to add new columns to existing tables
- [ ] T015 Create basic event consumer skeleton for testing purposes

---

## Phase 3: User Story 1 - Recurring Tasks

### Goal
Enable users to create tasks that repeat according to specified patterns (daily, weekly, monthly, etc.).

### Independent Test Criteria
1. User can create a task with recurrence pattern
2. System generates subsequent task instances according to the recurrence rules
3. Recurrence patterns are persisted and can be modified
4. Phase 4 functionality remains completely unchanged

### Tasks
- [ ] T016 [US1] Implement recurrence pattern model extending TodoItem
- [ ] T017 [US1] Add recurrence pattern field to task creation endpoint
- [ ] T018 [US1] Create Dapr-sidecar enabled recurring task service
- [ ] T019 [US1] Implement event subscriber to listen for task-created events
- [ ] T020 [US1] Build recurrence pattern parser and processor
- [ ] T021 [US1] Create logic to generate new task instances based on recurrence rules
- [ ] T022 [US1] Implement persistence for generated recurring tasks
- [ ] T023 [US1] Add API endpoints for recurrence pattern management
- [ ] T024 [US1] [P] Test recurring task generation functionality
- [ ] T025 [US1] [P] Verify backward compatibility with Phase 4 operations
- [ ] T026 [US1] [P] Create integration tests for recurrence workflow

---

## Phase 4: User Story 2 - Reminders

### Goal
Allow users to set due dates with automatic reminders sent before deadline.

### Independent Test Criteria
1. User can set due date and reminder time for tasks
2. System sends reminder notifications at specified time before due date
3. Reminders are delivered via appropriate channels
4. Phase 4 functionality remains completely unchanged

### Tasks
- [ ] T027 [US2] Implement reminder model extending TodoItem
- [ ] T028 [US2] Add reminder_time field to task creation and update endpoints
- [ ] T029 [US2] Create Dapr-sidecar enabled reminder service
- [ ] T030 [US2] Implement event subscriber to process task events for reminders
- [ ] T031 [US2] Build reminder scheduler using Dapr cron bindings
- [ ] T032 [US2] Create notification service to send reminder notifications
- [ ] T033 [US2] Implement reminder persistence and state management
- [ ] T034 [US2] Add API endpoints for reminder management
- [ ] T035 [US2] [P] Test reminder scheduling and delivery functionality
- [ ] T036 [US2] [P] Verify reminder delivery within 5-minute tolerance
- [ ] T037 [US2] [P] Create integration tests for reminder workflow

---

## Phase 5: User Story 3 - Priority and Tag Management

### Goal
Enable users to assign priority levels and tags to organize and prioritize tasks.

### Independent Test Criteria
1. User can assign priority levels (low, medium, high, urgent) to tasks
2. User can add multiple tags to tasks for categorization
3. Priority and tag information persist across sessions
4. Phase 4 functionality remains completely unchanged

### Tasks
- [ ] T038 [US3] Extend Todo model with priority and tags fields
- [ ] T039 [US3] Add priority field with enum validation to task endpoints
- [ ] T040 [US3] Implement tags as JSON array with validation
- [ ] T041 [US3] Create API endpoints for tag management and listing
- [ ] T042 [US3] Update task list endpoint to filter by priority
- [ ] T043 [US3] Implement server-side validation for priority values
- [ ] T044 [US3] [P] Add database indexes for efficient priority and tag queries
- [ ] T045 [US3] [P] Test priority assignment and filtering functionality
- [ ] T046 [US3] [P] Create integration tests for priority/tag features

---

## Phase 6: User Story 4 - Enhanced Search and Filtering

### Goal
Provide advanced search, filter, and sort capabilities for task management.

### Independent Test Criteria
1. User can search tasks by title, description, or tags
2. User can filter by priority, tags, due date range, or completion status
3. User can sort results by due date, priority, creation date, or alphabetically
4. Combined filters produce accurate intersection results
5. Phase 4 functionality remains completely unchanged

### Tasks
- [ ] T047 [US4] Implement enhanced search endpoint with full-text search capability
- [ ] T048 [US4] Add advanced filtering parameters to GET /api/tasks endpoint
- [ ] T049 [US4] Create sort functionality for task listing
- [ ] T050 [US4] Implement combined filter logic for intersection results
- [ ] T051 [US4] Add database indexes for optimized search and filtering
- [ ] T052 [US4] Build search result pagination functionality
- [ ] T053 [US4] [P] Test search functionality with various queries
- [ ] T054 [US4] [P] Test combined filter and sort scenarios
- [ ] T055 [US4] [P] Create comprehensive integration tests for search features

---

## Phase 7: Production Deployment

### Goal
Deploy the complete event-driven architecture to DigitalOcean Kubernetes with production-ready configuration.

### Independent Test Criteria
1. All services run correctly in DOKS environment
2. Event-driven architecture processes messages reliably in production
3. Dapr components configured for production-grade security and performance
4. All user stories function as expected in production

### Tasks
- [ ] T056 Create production-grade Helm charts for all services
- [ ] T057 Configure production Dapr components for DOKS
- [ ] T058 Set up production Kafka/Redpanda deployment
- [ ] T059 Configure secrets management for production
- [ ] T060 Create production ingress and SSL certificates
- [ ] T061 Deploy all services to DigitalOcean Kubernetes
- [ ] T062 [P] Test complete end-to-end workflow in production
- [ ] T063 [P] Verify 99.9% event delivery rate in production
- [ ] T064 [P] Monitor performance and optimize as needed
- [ ] T065 Document production operations procedures

---

## Phase 8: Polish & Cross-Cutting Concerns

### Goal
Address cross-cutting concerns and finalize the implementation.

### Tasks
- [ ] T066 Implement comprehensive logging across all services
- [ ] T067 Add monitoring and health check endpoints
- [ ] T068 Create comprehensive error handling and graceful degradation
- [ ] T069 Implement security scanning for container images
- [ ] T070 [P] Update documentation for new features and APIs
- [ ] T071 [P] Create user guides for new functionality
- [ ] T072 [P] Perform final integration testing of all features
- [ ] T073 [P] Verify all success criteria from specification
- [ ] T074 [P] Conduct final regression testing for Phase 4 compatibility