# Technology Stack

**Project:** YouTube Automation Agent
**Current Stage:** Phase 1 - Project Foundation
**Last Updated:** 2026-12-13

## 1. Technology Selection Principles

Technology selection will prioritize:

- Reliability and maintainability.
- Integration support with n8n.
- API availability and documentation.
- Scalability and performance.
- Cost and usage limits.
- Data security and privacy.
- Commercial usage and licensing terms.
- Ease of replacing external providers.

## 2. Implemented Infrastructure

| Technology | Version | Responsibility | Status |
|---|---|---|---|
| WSL2 Ubuntu | Existing installation | Linux development environment | Verified |
| Docker Desktop | 4.89.0 | Container environment | Verified |
| Docker Engine | 29.7.2 | Container runtime | Verified |
| Docker Compose | 5.5.0 | Service orchestration | Verified |
| n8n | 3.5.6 | Workflow automation | Running |
| PostgreSQL | 17 Alpine | n8n internal database | Healthy |
| Git | Not initialized | Version control | Pending |

## 3. Workflow Automation

### Selected Technology: n8n

Responsibilities:
- Workflow orchestration.
- AI agent coordination.
- API integrations.
- Scheduled automation.
- Human approval processes.
- Error handling and execution tracking.

n8n is the central automation engine, not the video rendering engine.

## 4. Database

### Selected Technology: PostgreSQL

Current responsibility:
- Store n8n internal application data.
- Persist workflows, credentials and execution records.
- Support reliable n8n operation.

Future application responsibility:
- Store channel configurations.
- Store research and keyword information.
- Store scripts and storyboards.
- Track media assets and approvals.
- Store publishing records and analytics.

Application data will use a separate logical database.

## 5. Containerization

### Selected Technology: Docker Compose

Responsibilities:
- Run n8n and PostgreSQL.
- Manage persistent volumes.
- Configure service networking.
- Define environment variables.
- Support reproducible local development.

Redis and distributed workers are not part of the initial deployment.

## 6. AI and LLM Integration

The AI provider has not yet been selected.

Potential providers will be evaluated based on:

- Reasoning and writing quality.
- Structured output support.
- Tool calling capabilities.
- API pricing and quotas.
- Reliability and latency.
- Data handling policies.

The system will use provider-independent integration patterns
where practical.

The n8n onboarding model connection is separate from the
AI credentials used by project workflows.

## 7. Research and Trend Discovery

Planned capabilities:
- Niche research.
- Keyword discovery.
- Trend analysis.
- Competitor analysis.
- YouTube video research.

Research sources and API providers will be selected during
the research workflow implementation phase.

No trend research integration is currently configured.

## 8. Media Generation

The following services are planned:

| Component | Candidate | Status |
|---|---|---|
| Image generation | Provider to be selected | Planned |
| Voice generation | ElevenLabs or alternative | Not finalized |
| Stock footage | Licensed media providers | Not finalized |
| Music and sound | Properly licensed sources | Not finalized |
| Subtitle generation | Suitable speech/text processing tools | Planned |

Provider selection will consider quality, licensing, pricing
and automation support.

## 9. Video Rendering

### Preferred Technology: FFmpeg

Responsibilities:
- Combine video scenes.
- Synchronize narration and audio.
- Add subtitles.
- Apply transitions.
- Export final video formats.

Rendering will be performed by a separate worker or external
rendering service.

The media worker implementation has not started.

## 10. Media Storage

### Planned Technology: S3-compatible storage

Responsibilities:
- Store generated images.
- Store audio and video assets.
- Store intermediate rendering files.
- Preserve final video outputs.
- Maintain asset references and metadata.

The storage provider has not been selected.

## 11. YouTube Integration

### Planned API: YouTube Data API v3

Responsibilities:
- Access authorized channel information.
- Upload videos.
- Set video metadata.
- Manage thumbnails.
- Schedule publication where supported.

OAuth 2.0 authorization is required.

YouTube integration has not been configured.

## 12. Analytics

### Planned API: YouTube Analytics API

Expected capabilities:
- Track video performance.
- Analyze watch time.
- Monitor audience engagement.
- Evaluate channel growth.
- Generate data-driven recommendations.

Analytics integration has not been implemented.

## 13. Version Control

### Planned Technology: Git and GitHub

Responsibilities:
- Maintain source code history.
- Version-control n8n workflow exports.
- Track documentation changes.
- Review project changes.
- Maintain a reproducible project structure.

Git repository initialization is pending.

## 14. Python Task Execution

The current n8n logs report that Python is unavailable in the
internal task-runner environment.

A separately configured external task runner or independent
Python service will be evaluated before Python-dependent
workflow execution.

The media worker may use Python where technically appropriate.

## 15. Current Technology Decisions

| Area | Decision | Status |
|---|---|---|
| Automation | n8n | Implemented |
| Database | PostgreSQL | Implemented |
| Containers | Docker Compose | Implemented |
| AI provider | Not selected | Pending |
| Research APIs | Not selected | Pending |
| Image provider | Not selected | Pending |
| Voice provider | Not finalized | Pending |
| Rendering | FFmpeg preferred | Planned |
| Media storage | S3-compatible | Planned |
| Publishing | YouTube Data API v3 | Planned |
| Analytics | YouTube Analytics API | Planned |
| Version control | Git and GitHub | Pending |

## 16. Technology Governance

- Pin tested dependency and container versions.
- Avoid unverified latest-version deployments.
- Review provider pricing and quotas before integration.
- Keep credentials outside source code.
- Test integrations before production use.
- Document technology changes and their rationale.
- Avoid introducing infrastructure without a clear requirement.

## 17. Status

The initial automation and database infrastructure is running.

AI, research, media generation, rendering, publishing and analytics
integrations remain planned implementation work.
