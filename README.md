# YouTube Automation Agent

An AI-powered YouTube content automation platform orchestrated with n8n.

The system aims to automate content research, script development, media
production, quality review, YouTube publishing and channel analytics.

## Project Objectives

- Discover niche opportunities, keywords and trending topics.
- Research competitors and evaluate content opportunities.
- Generate original, research-based video scripts.
- Verify factual claims and preserve source references.
- Generate or collect visual and audio assets.
- Render videos with synchronized narration and subtitles.
- Require human approval before publishing.
- Publish and optimize videos through YouTube APIs.
- Analyze channel performance and recommend improvements.

## Architecture

| Layer | Technology | Status |
|---|---|---|
| Workflow orchestration | n8n | Implemented |
| Infrastructure | Docker Compose | Implemented |
| n8n internal database | PostgreSQL | Implemented |
| Application database | Separate PostgreSQL database | Implemented |
| AI / LLM provider | To be selected | Planned |
| Media generation | External providers | Planned |
| Video rendering | FFmpeg / rendering service | Planned |
| Media storage | S3-compatible storage | Planned |
| YouTube publishing | YouTube Data API | Planned |
| Channel analytics | YouTube Analytics API | Planned |

See `docs/architecture.md` for the target architecture.

## Repository Structure

- `workflows/` — Exported n8n workflows, organized by responsibility.
- `media_worker/` — Planned media processing and rendering service.
- `database/` — Application database migrations.
- `infra/` — Infrastructure configuration.
- `scripts/` — Development and maintenance utilities.
- `tests/` — Automated tests.
- `docs/` — Project and operational documentation.

## Local Development Requirements

- Windows with WSL2 Ubuntu, or a native Linux environment.
- Docker Engine accessible from the development environment.
- Docker Compose v2 or compatible Compose CLI.
- A browser for the n8n editor.

## Quick Start

1. Copy `.env.example` to `.env` only when setting up a fresh instance.
2. Generate unique database and n8n encryption secrets.
3. Set restrictive permissions on `.env`.
4. Validate the Compose configuration:

   `docker compose config --quiet`

5. Start the services:

   `docker compose up -d`

6. Open `http://localhost:5678`.

See `docs/setup-guide.md` for complete instructions.

## Documentation

- `docs/project-requirements.md` — Functional and non-functional requirements.
- `docs/architecture.md` — Current deployment and target system architecture.
- `docs/technology-stack.md` — Technology decisions and rationale.
- `docs/workflow-inventory.md` — Workflow catalogue and implementation status.
- `docs/security.md` — Security controls and operational rules.
- `docs/setup-guide.md` — Local setup, operation and troubleshooting.


## Current Project Status

**Phase 2 — Niche & Trend Research: Core Workflows Implemented and Tested**

Implemented and verified:
- Docker Compose deployment with n8n and PostgreSQL.
- Separate application database: `youtube_agent_app`.
- `SYS-00 | Platform Smoke Test`.
- `SYS-01 | Central Error Handler`, including verified failure tracking for keyword, trend, competitor, topic scoring and research brief runs.
- `RES-01 | Channel Configuration`, including validation and parameterized PostgreSQL insertion.
- `RES-02 | Keyword Research`, using YouTube Data API v3.
- `RES-03 | Trend Discovery`, including raw recent video snapshots.
- `RES-04 | Competitor Analysis`, including public channel and recent video snapshots.
- `RES-05 | Topic Scoring`, including independent editorial scoring, ranking and persistence verification.
- `RES-06 | Research Brief`, including structured source-backed briefs and persistence verification.
- Research run tracking, normalized video evidence and trend snapshots.
- Profile-linked keyword, trend and competitor research.
- Shared workflow error logging and failed research run tracking.
- Database migrations 001–009.
- Production workflow exports for SYS-00, SYS-01, RES-01, RES-02, RES-03, RES-04, RES-05 and RES-06.

RES-02 currently stores YouTube video metadata, statistics and tags in PostgreSQL. Its `total_results_estimate` field stores the API's approximate result count; it is not monthly keyword search volume.

Not yet implemented:
- Automated research and candidate generation.
- AI agents and model-provider integration.
- Script generation and fact-checking.
- Media generation and video rendering.
- Human approval workflows.
- YouTube OAuth publishing and channel analytics.
- Automated API data retention, historical derived-data cleanup and production compliance review.

## Security

- Never commit `.env` or API credentials.
- Keep the n8n encryption key backed up securely.
- Keep the local editor bound to localhost.
- Use HTTPS for any public deployment.
- Require human approval before publishing content.
- Respect copyright, licensing and platform policies.

## Development Principles

- Build in small, testable modules.
- Export and version-control n8n workflows.
- Keep secrets out of workflow exports and logs.
- Document implemented features separately from planned features.
- Prefer reliable, original and useful content over mass production.
