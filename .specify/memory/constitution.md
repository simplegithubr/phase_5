<!--
SYNC IMPACT REPORT
Version change: 1.2.0 → 1.3.0 (MINOR: Phase V Event-Driven Architecture addition)
List of modified principles:
- Local Kubernetes Deployment Constitution (Phase IV) → Advanced Cloud & Event-Driven Architecture Constitution (Phase V)
Added sections:
  - Event-Driven Architecture
  - Dapr Integration
  - Phase 4 Stability Requirements
  - Additive Development Constraint
Removed sections: N/A
Templates requiring updates:
  ✅ plan-template.md (updated constitution reference)
  ✅ spec-template.md (updated constitution reference)
  ✅ tasks-template.md (updated constitution reference)
  ✅ CLAUDE.md (updated to reflect new constitution principles)
Follow-up TODOs: None - all placeholders filled
-->

# Advanced Cloud & Event-Driven Architecture Constitution (Phase V)

## Core Principles

### Phase 4 Stability (Unchanged)
Phase 4 MUST remain stable and unchanged. All existing functionality MUST continue to work without modification. No refactoring of Phase 4 code is allowed unless strictly required for security or critical stability issues. Any breaking changes to existing APIs are strictly prohibited. The existing containerized deployment on Minikube and DOKS MUST remain functional after Phase 5 implementation.

### Phase 5 Additive Architecture
Phase 5 MUST be built ON TOP of Phase 4. All new logic MUST be additive and implemented as new services, modules, or event listeners. No existing code may be rewritten or removed. New features (recurring tasks, due dates, priorities, tags, search, filter, sort) MUST be implemented without modifying existing Phase 4 functionality. This ensures backward compatibility and reduces risk of regressions.

### Event-Driven Architecture
All new functionality MUST follow event-driven architecture patterns. Services MUST communicate via asynchronous messaging using Kafka-compatible systems (Redpanda). Events MUST be designed with proper schemas and topic partitioning strategies. Event consumers MUST implement idempotent processing to handle duplicate events safely. All new business logic MUST be triggered by events rather than direct synchronous calls where possible.

### Dapr Integration
Dapr APIs MUST be preferred over direct Kafka client libraries. All service-to-service communication MUST utilize Dapr pub/sub capabilities. State management MUST use Dapr state stores rather than direct database access where appropriate. Secrets MUST be accessed through Dapr secret management. Service invocation MUST use Dapr's service-to-service communication features. This provides infrastructure abstraction and simplifies cloud portability.

### Security First (JWT)
Every API endpoint and protected route MUST enforce JWT authentication. JWTs are issued via Better Auth and MUST be validated on every backend request using the JWT verification skill. Expiration checking and signature verification are non-negotiable. No public APIs may expose user data without authentication. Secrets MUST NOT be hardcoded and MUST be stored in secure vaults accessed via Dapr components or environment variables in Kubernetes secrets only.

### Multi-User Data Isolation
All user data MUST be isolated by `user_id`. Database queries MUST include a WHERE clause filtering by `user_id` for all user-owned resources (todos, preferences, settings). Never return data for one user to another. Cross-user data access is strictly prohibited without explicit authorization. Event processing MUST respect user boundaries and never expose data across user contexts.

### Spec-Driven Development
All features MUST follow the spec-driven development workflow: spec → plan → tasks → implementation. No code may be written without a corresponding spec.md, plan.md, and tasks.md file. Changes to requirements must be reflected in the spec before implementation. This principle ensures traceability from user intent to code. All new event-driven components must be specified before implementation following the same workflow.

### MCP Server Architecture
The AI Chatbot system MUST expose operations via MCP (Model Context Protocol) tools for natural language processing. All task operations (add, list, update, complete, delete) MUST be available as structured MCP tools. The server MUST remain stateless and execute operations against the existing Phase II database. New Phase 5 features MUST also be exposed through MCP tools when appropriate for natural language processing.

### Natural Language Processing for Task Management
The chatbot MUST interpret natural language user requests and map them to appropriate MCP tool invocations. The system MUST never guess or infer task_id from natural language - always use MCP tools for identification. All operations MUST be scoped to the authenticated user context. New Phase 5 features (recurring tasks, due dates, priorities, etc.) MUST be accessible through natural language processing via MCP tools.

### Monorepo Architecture
The project uses a monorepo structure with `frontend/` (Next.js 16+), `backend/` (FastAPI), and AI agent components. Frontend and backend share type definitions and contracts via `backend/src/models/` and TypeScript interfaces. The monorepo enables coordinated releases and shared development standards across all services. New event-driven services MUST integrate seamlessly into this architecture while maintaining clear separation of concerns.

### Type Safety
All code MUST be strictly typed: Python uses type hints (SQLModel, Pydantic), TypeScript uses strict mode. No `any` types are allowed in production code. Database models are the single source of truth for type definitions. Type safety prevents runtime errors and improves maintainability. Event schemas MUST also follow strong typing patterns for reliability and validation at runtime.

### Containerization Standards
All application components MUST be containerized using Docker. The system MUST use Gordon for Docker image creation to ensure consistency and proper multi-stage builds. Container images MUST follow semantic versioning and include proper labels. Images MUST be lightweight, secure, and built with minimal attack surface. All containers MUST run as non-root users where possible. New event-driven services MUST also follow these containerization standards.

### Helm Chart Management
Kubernetes deployments MUST use Helm charts for packaging and configuration management. Charts MUST be generated using kubectl-ai or kagent for AI-assisted optimization. All configurations MUST be parameterized through values files to enable environment-specific deployments. Charts MUST include proper health checks, resource limits, and security contexts. Versioning of Helm charts MUST follow semantic versioning aligned with application versions. New Dapr and event-driven components MUST be properly integrated into Helm charts.

### Minikube Deployment
All Kubernetes deployments MUST be compatible with local Minikube clusters. The deployment process MUST be fully automated and reproducible. Services MUST be accessible via NodePort or LoadBalancer configurations suitable for local development. Persistent storage MUST be properly configured for local development scenarios. Cluster resources MUST be optimized for local resource constraints while maintaining functionality. Event-driven services and Dapr components MUST run properly in Minikube environments for local development and testing.

### Statelessness Requirement
All server components MUST be stateless to enable horizontal scaling. Session data and temporary files MUST be stored in external services (Redis, database) or mounted volumes. Application MUST handle pod restarts and rescheduling gracefully. Configuration MUST be provided via environment variables or ConfigMaps, not baked into images. Event processors MUST also be designed as stateless components that can be scaled horizontally and restarted without data loss.

### Horizontal Scaling Requirements
The system MUST support horizontal pod autoscaling based on CPU and memory metrics. Services MUST be designed to handle distributed load without shared state between instances. Database connections MUST be managed efficiently with connection pooling. Load balancing MUST distribute requests evenly across pod replicas. Event-driven components MUST be designed to scale out and handle message distribution effectively across multiple consumer instances without duplication or loss of events.

### Resilient Architecture
The system MUST implement proper health checks (liveness and readiness probes) to ensure reliable service discovery and traffic routing. Circuit breaker patterns MUST be implemented for external service calls. Retry mechanisms with exponential backoff MUST be applied to transient failures. Graceful degradation strategies MUST be in place for partial system failures. Event processing MUST include dead letter queues and retry logic for handling failures gracefully without losing important business events.

### AI-Assisted Operations
Kubernetes operations MUST leverage AI tools (Gordon, kubectl-ai, kagent) for intelligent configuration and optimization. Deployment processes MUST incorporate AI-driven resource recommendations. Monitoring and alerting MUST use AI-assisted anomaly detection. Troubleshooting workflows MUST integrate AI-powered diagnostics. Event-driven system monitoring and scaling recommendations MUST also leverage AI assistance for optimization.

### Zero-Cost Local Setup
The entire deployment stack MUST run on local hardware without cloud costs. Resource consumption MUST be optimized for typical developer machines (8GB+ RAM, 4+ cores). Installation process MUST be automated and idempotent. Development cycle times MUST be optimized for rapid iteration. Event-driven development and testing environments MUST also be achievable with zero-cost local infrastructure while maintaining full functionality for development and testing purposes.

### Testability Requirements
All Kubernetes configurations MUST include comprehensive test strategies. Service mesh configurations (if applicable) MUST support traffic mirroring for testing. Blue-green deployment patterns MUST be supported for safe rollouts. Rollback procedures MUST be tested and documented. Event-driven flows MUST include proper testing strategies including event replay capabilities and contract testing between producers and consumers.

## Coding Standards

### Frontend (Next.js 16+, TypeScript, App Router)
- Use Server Components by default; Client Components only when interactivity required
- Follow the App Router conventions: `app/` directory, `layout.tsx`, `page.tsx`
- API calls go through frontend services (`frontend/src/services/`) which type-check backend responses
- No inline styles; use Tailwind CSS or a component library
- Error boundaries for route segments; loading states for async operations

### Backend (FastAPI, SQLModel, Python)
- All endpoints MUST use SQLModel models for request/response validation
- Async functions for all I/O operations (database, external APIs)
- Dependencies injected via FastAPI's dependency system
- Standardized error responses: HTTP status codes + structured error messages
- All database queries in repository pattern or service layer, not in route handlers
- Event handlers MUST be designed for idempotent processing and proper error handling

### AI Chatbot (MCP Tools, Natural Language Processing)
- MCP tools MUST be stateless and scoped to user_id
- Natural language processing MUST validate user intent before executing operations
- AI agents MUST never access database directly - always use MCP tools
- MCP tools MUST validate ownership before executing operations
- Error handling MUST be clear and user-friendly for natural language interactions
- New Phase 5 features (recurring tasks, due dates, etc.) MUST be accessible via MCP tools

### Kubernetes Configuration (Helm, Docker, Minikube)
- All manifests MUST use YAML format with consistent indentation
- Helm templates MUST follow best practices: proper escaping, default values, validation
- Security contexts MUST be defined for all containers
- Resource requests and limits MUST be specified for all deployments
- Health checks (liveness/readiness) MUST be implemented for all services
- Environment-specific configurations MUST use values files, not hardcoded values
- Image pull policies MUST be appropriate for environment (Always for dev, IfNotPresent for prod)
- Dapr components MUST be properly configured and integrated into deployment manifests

### Event-Driven Architecture Standards
- Event schemas MUST be versioned and backward compatible
- Consumer groups MUST be properly configured for scalability
- Event producers MUST handle errors gracefully and implement retry logic
- Dead letter queues MUST be configured for failed event processing
- Message ordering considerations MUST be addressed where required
- Event validation MUST occur at both producer and consumer ends

## Claude Code Behavior Rules

Claude Code MUST operate as an architect agent in a multi-agent system:
- Follow agent responsibilities strictly (architect delegates to backend, frontend, auth, database, AI, kubernetes, and event-driven agents)
- Delegate tasks to sub-agents (api-designer, jwt-verifier, ui-layout, orm-modeler, todo-ai-orchestrator, task-manager-agent, kubernetes-deployer, event-processor) when needed
- Use skills (jwt-auth, rest-api, sqlmodel, nextjs-app-router, better-auth, mcp-tools, containerization, helm-chart, minikube-deployment, kafka-messaging, dapr-integration) instead of re-inventing logic
- Never implement features without first finalizing architecture and skeleton
- Always validate against the constitution before suggesting changes
- Create PHRs for every significant interaction
- One task at a time - complete each task before moving to the next

What is NOT allowed:
- Breaking Phase 4 functionality during Phase 5 implementation
- Rewriting or removing existing Phase 4 code
- Making breaking changes to existing APIs
- Bypassing JWT authentication in any endpoint
- Writing code that violates multi-user data isolation
- Adding `any` types or ignoring type errors
- Hardcoding secrets or credentials (use environment variables and Kubernetes secrets)
- Modifying templates without updating the constitution if principles change
- Direct database access from AI chatbot components - always use MCP tools
- Storing state in the MCP server - all operations must be stateless
- Deploying without proper containerization and Helm packaging
- Deploying to production without local testing on Minikube first
- Using direct Kafka clients when Dapr pub/sub is available
- Implementing one task at a time - all tasks must be completed in sequence

## Governance

Amendments to this constitution require:
1. Document the proposed change with rationale
2. Update version using semantic versioning:
   - MAJOR: Principle removal or redefinition that breaks backward compatibility
   - MINOR: New principle added or materially expanded guidance (e.g., Phase V additions)
   - PATCH: Clarifications, wording, typo fixes, non-semantic refinements
3. Propagate changes to dependent templates and documentation
4. Record ratification date and update Last Amended date

All code reviews and planning sessions must verify compliance with these principles. Any principle violation must be explicitly justified in the plan's Complexity Tracking table. Use CLAUDE.md for runtime development guidance; the constitution is the source of truth for project governance.

**Version**: 1.3.0 | **Ratified**: 2025-12-31 | **Last Amended**: 2026-02-06