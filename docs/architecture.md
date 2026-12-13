# System Architecture

## 1. Project Overview

YouTube Automation Agent is an AI-powered YouTube content production
platform orchestrated by n8n.

The system is designed to automate content research, topic selection,
script generation, media production, quality assurance, publishing
and channel analytics.

n8n acts as the central workflow orchestration engine. AI services
handle intelligent content tasks, while separate services handle
media generation, video rendering and storage.

## 2. Architecture Principles

- Modular and reusable n8n workflows.
- Provider-independent AI integrations.
- Separation of application data and n8n internal data.
- Human approval before publishing.
- Secure API key and credential management.
- Reliable execution, retry and error-handling mechanisms.
- Independent scaling of resource-intensive media processing.
- Traceability of generated content and source assets.

## 3. Current Infrastructure

| Component | Technology | Current Status |
|---|---|---|
| Automation engine | n8n 3.5.6 | Running |
| Internal database | PostgreSQL 17 | Healthy |
| Containerization | Docker Compose | Running |
| Persistent storage | Docker named volumes | Configured |
| Workflow execution | n8n Editor | Verified |
| Database persistence | PostgreSQL | Verified |
| Git version control | Git | Not initialized |

Local n8n editor:

http://localhost:5678

## 4. Target System Architecture

The following diagram describes the planned system. It does not
indicate that every component has already been implemented.

~~~mermaid
flowchart TD
    U["User / Admin"] --> N["n8n Orchestrator"]
    N --> R["Research Workflows"]
    R --> S["Supervisor AI Agent"]
    S --> SC["Script Generation"]
    SC --> FC["Fact Checking"]
    FC --> A{"Script Approval"}
    A -->|Approved| M["Media Production"]
    A -->|Revision| SC
    M --> V["Video Rendering Worker"]
    V --> Q["Quality Assurance"]
    Q --> B{"Final Approval"}
    B -->|Approved| Y["YouTube Publishing"]
    B -->|Revision| M
    Y --> AN["Analytics"]
    AN --> N

    N <--> DB[("n8n PostgreSQL")]
    N <--> APP[("Application Database")]
    M <--> ST[("Media Storage")]
~~~

## 5. Component Responsibilities

### 5.1 n8n Orchestrator

- Coordinate triggers and workflows.
- Execute reusable sub-workflows.
- Connect AI services and external APIs.
- Manage retries and error handling.
- Coordinate human approval.
- Track processing status.

### 5.2 AI Agent Layer

The planned AI layer consists of a Supervisor Agent and specialist
agents.

Responsibilities include:

- Research and evaluate content opportunities.
- Analyze keywords and competing content.
- Generate original video scripts.
- Create scene-by-scene storyboards.
- Assist with fact-checking.
- Generate SEO metadata.
- Analyze channel performance.

### 5.3 Research Layer

- Collect niche and keyword information.
- Discover relevant trending topics.
- Analyze publicly available competitor information.
- Preserve research sources.
- Score and prioritize content opportunities.

### 5.4 Media Production Layer

- Generate or retrieve visual assets.
- Generate voiceovers.
- Prepare subtitles.
- Assemble video scenes.
- Render final videos using FFmpeg or a dedicated rendering service.

### 5.5 YouTube Integration Layer

- Authenticate through OAuth 2.0.
- Upload approved videos.
- Manage titles and descriptions.
- Set approved thumbnails.
- Schedule video publication.
- Retrieve available channel and video analytics.

## 6. Database Architecture

The existing PostgreSQL instance currently stores n8n internal data.

A separate logical application database will be introduced for
YouTube Automation Agent application data.

Planned application entities include:

- Channel configurations.
- Research topics and source references.
- Keywords and research results.
- Scripts and storyboards.
- Media assets and licensing metadata.
- Human approval records.
- Publishing history.
- Analytics snapshots.
- Growth recommendations.

Application tables must not be mixed with n8n internal tables.

## 7. Media Processing Architecture

Video rendering will run in a separate worker or external rendering
service instead of performing heavy rendering inside the n8n
main process.

The rendering worker will receive structured jobs and return:

- Rendering job identifier.
- Processing status.
- Output file reference.
- Video metadata.
- Error information when applicable.

The worker will be independently testable and maintainable.

## 8. Human Approval Architecture

Human approval is required at four important stages:

1. Topic approval.
2. Script approval.
3. Final video approval.
4. Publishing approval.

An automated process must not publish a video merely because
content generation has completed.

Every approval decision should have a recorded status and timestamp.

## 9. Scalability

The initial deployment uses a single n8n instance and PostgreSQL.

Redis and n8n queue mode may be introduced when workload and
concurrency requirements justify them.

The rendering worker and media storage should be scalable
independently from the n8n orchestration engine.

## 10. Security and Reliability

- Store secrets outside source code.
- Use n8n credential management for API credentials.
- Validate AI-generated structured outputs.
- Treat external research content as untrusted input.
- Prevent duplicate publishing operations.
- Add timeout and retry policies to external integrations.
- Keep execution logs and error information.
- Preserve source and licensing information for media assets.
- Require human approval before publication.

## 11. Current Limitations

The following components are planned but not yet implemented:

- Niche and trend research integrations.
- AI provider connections.
- Supervisor and specialist agents.
- Script generation and fact-checking workflows.
- Image and voice generation integrations.
- Video rendering worker.
- Application database schema.
- Human approval workflows.
- YouTube OAuth and publishing.
- Analytics and growth recommendations.

The current n8n startup logs also report that Python is missing
from the internal task-runner environment. An external task runner
must be configured and tested before relying on Python Code nodes.

## 12. Architecture Status

Current development stage:

Phase 1 - Project Foundation.

The architecture will be updated as individual components are
implemented, tested and verified.

Planned features must not be represented as completed features.
