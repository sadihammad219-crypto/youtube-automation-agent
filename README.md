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
| AI / LLM provider | Groq — GPT-OSS 120B | Implemented and Tested |
| Media generation | Cloudflare Workers AI and local Kokoro TTS | Static image and narration drafts tested |
| Video rendering | FFmpeg / rendering service | Planned |
| Media storage | PostgreSQL BYTEA; future S3-compatible storage | Draft persistence implemented |
| YouTube publishing | YouTube Data API | Planned |
| Channel analytics | YouTube Analytics API | Planned |

See `docs/architecture.md` for the target architecture.

## Repository Structure

- `workflows/` — Exported n8n workflows, organized by responsibility.
- `media_worker/` — Local Kokoro TTS worker and future media processing services.
- `compose.tts.yaml` — Optional Docker Compose profile for local narration inference.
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

**Phase 5 — Media Workflow Development: In Progress**

Phase 4 script workflows are implemented and tested within the manual Shorts scope. MED-01 provides deterministic storyboard draft construction. MED-02 provides explicitly authorized static image draft generation. MED-03 implements optional stock footage candidate metadata collection, with verified no-footage execution and synthetic search/cache integration. MED-04 provides verified, separately authorized local Kokoro narration draft generation.

Phase 3 core draft-generation agents are implemented. Live analytics and automatic specialist-agent dispatch remain pending.

Phase 2 core research workflows are implemented and tested. API data retention and production compliance work remain pending.

Implemented and verified:
- Docker Compose deployment with n8n and PostgreSQL.
- Separate application database: `youtube_agent_app`.
- `SYS-00 | Platform Smoke Test`.
- `SYS-01 | Central Error Handler`, supporting failure tracking across seventeen application run tables and image-generation, footage-search and voice-generation requests.
- `RES-01 | Channel Configuration`, including validation and parameterized PostgreSQL insertion.
- `RES-02 | Keyword Research`, using YouTube Data API v3.
- `RES-03 | Trend Discovery`, including raw recent video snapshots.
- `RES-04 | Competitor Analysis`, including public channel and recent video snapshots.
- `RES-05 | Topic Scoring`, including independent editorial scoring, ranking and persistence verification.
- `RES-06 | Research Brief`, including structured source-backed briefs and persistence verification.
- `AGT-01 | Supervisor Agent`, including Groq structured output, validated draft task plans, token tracking and persistence verification.
- `AGT-02 | Research Agent`, including source-linked research analysis, research gaps, editorial recommendations and verified report persistence.
- `AGT-03 | Scriptwriter Agent`, including recorded human research approval, manual and sub-workflow execution, deterministic claim construction, timed segments and verified draft persistence.
- `SCR-01 | Script Generation`, including synchronous AGT-03 invocation, validated configuration and completion verification.
- `SCR-02 | Script Validation`, including read-only V1/V2/V3 structural validation, reusable sub-workflow execution, source integrity and SHA-256 script snapshot fingerprinting.
- `SCR-03 | Fact-checking`, including synchronous structural validation, snapshot-bound AGT-04 assessment and completion reconciliation.
- `AGT-04 | Fact-checking Agent`, including revision-aware supplied-evidence assessment of original and revised scripts, unregistered claim detection, verdict reconciliation and verified report persistence.
- `SCR-04 | Script Revision`, including targeted segment revision, deterministic reconstruction, versioned draft persistence and fact-check finding traceability.
- `APR-02 | Script Approval`, including recorded human editorial approval, exact snapshot validation and a read-only creative planning authorization gate.
- `AGT-05 | Creative Agent`, including approval-gated visual planning, timed storyboard scenes, proposed asset requirements and creative review warnings.
- `MED-01 | Storyboard Creation`, including approval-gated deterministic scene timelines, asset manifests, preserved creative review warnings and verified storyboard persistence.
- `MED-02 | Image Generation`, including separate human scope approval, provider authorization, bounded image requests, immutable image storage and verified batch completion.
- `MED-03 | Footage Collection`, including conditional eligibility, human search authorization, bounded reservations, response caching and candidate metadata reconciliation. Live provider search remains pending.
- `MED-04 | Voice Generation`, including approved narration snapshots, bounded request reservations, one-time worker claims, local CPU inference, immutable WAV storage and verified audio batch completion.
- `AGT-06 | SEO Agent`, including version-specific metadata drafts, source-linked descriptions, title normalization and relevance-based keyword recommendations.
- `AGT-07 | Analytics Agent`, partially implemented and tested using synthetic fixtures, deterministic metrics, structured interpretations and test-only reports.
- Research run tracking, normalized video evidence and trend snapshots.
- Profile-linked keyword, trend and competitor research.
- Shared workflow error logging and failure tracking across seventeen application run tables and three request tables.
- Database migrations 001–025.
- Twenty-four repository workflow exports: SYS-00, SYS-01, RES-01 through RES-06, AGT-01 through AGT-07, SCR-01 through SCR-04, APR-02, and MED-01 through MED-04.

RES-02 currently stores YouTube video metadata, statistics and tags in PostgreSQL. Its `total_results_estimate` field stores the API's approximate result count; it is not monthly keyword search volume.

AGT-01 uses Groq with `openai/gpt-oss-120b` to generate structured plans from independently curated research briefs. It validates five specialist-agent tasks, assigns dependencies and records approval requirements. Execution remains draft-only; no agents are dispatched and publication is not authorized.

AGT-02 manually consumes the supervisor research task and original curated research brief. It preserves original evidence separately from model analysis, validates source references and saves a structured research report. Reports remain unverified drafts pending human review.

AGT-03 requires an explicit human-approved research report and verifies the approved snapshot before generating a script. It uses Groq structured text units to deterministically construct timed narration, on-screen text and exact source-linked factual claim records. Scripts remain unverified drafts requiring downstream fact-checking and human script review. Research approval does not authorize publication.

AGT-04 assesses complete script narration, on-screen text and registered claims against supplied curated evidence. It supports original V1 scripts and separately persisted V2/V3 revisions through the same workflow. It preserves the selected script snapshot and version identity, identifies additional factual assertions, validates evidence references and independently recalculates verdict counts and recommendations in PostgreSQL.

AGT-04 reports remain unverified AI assessments requiring human review. Repeated executions demonstrated variability in additional claim detection. V3 supplied-evidence human fact-check approval is recorded separately from AI assessment reports. Separate V3 human script approval is implemented through APR-02. AGT-05 consumes the approved creative planning gate. Independent external source verification, automatic dispatch and publication authorization remain pending.

SCR-04 creates a separate V2 Shorts draft from the original script and linked AGT-04 assessments, and a V3 draft from V2 plus a recorded human revision-required decision. It reconciles findings across reports, requests targeted revisions through Groq and reconstructs the complete script while preserving unchanged segments, original timing and source evidence.

The revision workflow records change history, finding coverage, claim references, normalization events and estimated narration pacing. Revised scripts can be reassessed through AGT-04. V1/V2 execution and controlled failure evidence predates the V3 integration. V3 revision (253), reassessment (264), snapshot linkage and separate human fact-check approval were verified during stepwise development. New V3-specific controlled failure and clean all-version live regression remain pending. Downstream dispatch and publication remain unauthorized.

Not yet implemented:
- Automated external source discovery and candidate generation.
- Live AGT-07 analytics integration and automatic task dispatch.
- Automated stale-run recovery.
- Independent external source verification, V4+ revision cycles, and approval revocation and supersession.
- Final storyboard and image approval, asset licensing verification, live stock footage search and retrieval, final narration cleanup and timeline alignment, subtitle preparation and video rendering.
- Authenticated human review interfaces and remaining approval workflows.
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

## Human Fact-Check Review

The implemented V3 Shorts path includes administrator-recorded human
fact-check decisions, exact script and report snapshots, and a
human-review-directed revision cycle.

Migration 015 introduces human review records and linked report
snapshots. Migration 016 adds parent revision and human review
references to script revision runs.

The tested V3 draft has a separate human supplied-evidence approval
record. The original AI assessment remains unchanged.

This approval does not constitute independent external verification,
final script approval, production authorization or permission to publish.

## Human Script Approval

APR-02 provides a separate, read-only script approval workflow.
Migration 017 introduces human editorial approval decisions,
eligible script candidates and the creative approval gate.

The V3 Shorts draft has a recorded human editorial approval.
Pre-approval and post-approval execution tests passed.

The approved scope is creative planning only. The application
role has SELECT-only access to approval objects.

Actual audio timing and visual readability remain unverified.
Independent external source verification has not been performed.

## Creative Agent

AGT-05 manually consumes approved script and supervisor task
context through the APR-02 creative approval gate.

Migration 018 introduces eligible creative contexts, tracked agent
runs, structured storyboard plans and database integrity triggers.

The tested V3 Shorts execution produced four storyboard scenes,
twelve proposed asset requirements, eight review warnings and
sixteen normalization entries using Groq GPT-OSS 120B.

Approved narration, on-screen text, timing, registered claims and
source evidence remain unchanged.

Successful execution 277 and controlled failure 285 were verified.
The Creative Plan remains an unverified draft pending human review.

Asset generation, licensing verification, actual audio timing,
automatic dispatch, media production and YouTube publication
remain outside the implemented scope.


## SEO Agent

AGT-06 prepares source-linked metadata drafts through manual execution
using the approved V3 script and a completed AGT-05 creative draft.

Migration 019 introduces an eligible SEO context, execution tracking,
metadata persistence and database integrity triggers.

The tested Shorts path produces a primary keyword, a title, two
alternative titles, a cited description, twelve tags, three hashtags
and two optimization recommendations.

The assigned title and description limits are enforced. Original
source evidence and creative plan lineage are preserved.

An unsupported frequency term in the proposed title was detected
and normalized. The original proposal remains available for audit.

Successful execution 290 and controlled failure 298 were verified.
At the AGT-06 milestone, the Central Error Handler supported twelve application run tables.

SEO metadata remains an unverified draft pending human review.
Search volume, keyword competition, CTR and ranking are not verified.

Creative visual approval, actual audio timing, asset licensing,
media generation, automatic dispatch and publication remain pending.

## Analytics Agent

AGT-07 provides a manually executed, synthetic-only analytics
validation foundation.

Migration 020 introduces administrator-created synthetic input
snapshots, deterministic PostgreSQL metric calculation, tracked
agent runs and structured test-only reports.

Successful execution 301 verified four synthetic records, four
findings and three recommendations. Aggregate metric reconciliation,
snapshot integrity and zero-view ratio handling passed.

The model generated qualitative interpretations. Numeric evidence
was calculated independently in PostgreSQL. Original proposals,
nine normalization entries and seven review warnings were preserved.

Controlled failure execution 311 verified central error handling.
At the AGT-07 milestone, SYS-01 supported thirteen application run tables.

The failure test used the separate controlled-error workflow.
AGT-07's own failure path remains untested.

No actual YouTube Analytics data has been collected.
Production analytics, growth recommendations, automatic dispatch
and publication remain unauthorized.

Live post-publication analytics and ANA-01 through ANA-04
remain planned.


## Script Generation Orchestration

SCR-01 provides a manually initiated script generation workflow
that synchronously invokes AGT-03.

AGT-03 supports both its original manual execution branch and
a validated sub-workflow input branch.

Structured narration and on-screen text units are used to
construct exact source-linked claim records deterministically.
This resolves observed claim-text membership failures without
relaxing existing validation requirements.

Successful child execution 324 verified four segments and
three claims. Full SCR-01 parent execution 326 completed with
four segments and eight claims.

Both generated scripts are independent V1 drafts requiring
structural validation, fact-checking and human editorial approval.

The existing scriptwriter_v1 persistence contract, migration 012,
research approval gate and Central Error Handler are preserved.

No additional database migration is introduced.

Both workflows remain inactive for manual execution.
Automatic dispatch, creative planning and publication are not
authorized for the newly generated drafts.

Independent factual verification, measured audio timing,
long-form execution and fresh direct-manual AGT-03 regression
testing remain outstanding.


## Standalone Script Validation

SCR-02 independently validates stored original and revised
script drafts without making external API requests.

It checks approved research context, version identity,
revision lineage, immutable evidence, segment timing,
registered claim membership and source references.

Live V1, V2 and V3 validation passed.

| Version | Segments | Claims | Sources | Estimated WPM | Pacing warnings |
|---|---:|---:|---:|---:|---:|
| V1 | 4 | 8 | 3 | 127 | 4 |
| V2 | 4 | 3 | 3 | 151 | 2 |
| V3 | 4 | 3 | 3 | 135 | 3 |

A deliberately mismatched revision UUID and version number
was rejected. Six additional in-memory validator rejection
tests passed.

The final V1 regression passed after correcting the query
parameter expression.

SCR-02 uses a read-only PostgreSQL query and deterministic
JavaScript. It does not create new script versions or
modify existing approval records.

No additional database migration, API provider or LLM
token usage is required.

Structural validation does not establish factual correctness,
complete factual claim coverage or measured audio timing.

SCR-02 grants no human approval or downstream authorization.
SCR-03 now consumes SCR-02 validation results through synchronous sub-workflow execution.

## Snapshot-Bound Fact-Checking

SCR-03 orchestrates fresh SCR-02 structural validation and
AGT-04 supplied-evidence assessment of the same stored script.

SCR-02 returns a PostgreSQL-computed SHA-256 script fingerprint.
AGT-04 checks the selected version and fingerprint before creating
an assessment run, and SCR-03 reconciles the completed result.

| Verified execution | Original V1 | Revised V2 |
|---|---|---|
| SCR-03 execution | 356 | 364 |
| SCR-02 execution | 351 | 365 |
| AGT-04 execution | 355 | 366 |
| Snapshot integrity | Passed | Passed |
| Claim reconciliation | Passed | Passed |
| Review status | pending_review | pending_review |

An invalid fingerprint was rejected without creating a
new application run or assessment report.

AGT-04 manual execution remains available.
Existing human review and approval records remain unchanged.

No new database migration or separate orchestration run table
was introduced by SCR-03. Migrations 001–020 and the thirteen-table Central
Error Handler were preserved at that milestone.

Successful orchestration does not establish factual correctness,
independent source verification or human approval.

V3 end-to-end SCR-03 testing, fresh direct-manual AGT-04 regression
and live regression after the final dynamic Boolean mapping
correction remain outstanding.

All script workflows remain inactive for manual execution.
Automatic dispatch and publication remain unauthorized.


## Storyboard Creation

MED-01 converts the exact approved script and completed
AGT-05 creative plan into a deterministic storyboard draft.

Migration 021 introduces approval-aware eligibility,
storyboard run tracking, immutable storyboard snapshots
and database validation triggers.

The workflow does not invoke an additional LLM or external
media generation API.

| Verified property | Result |
|---|---|
| Successful executions | 370 and 375 |
| Full workflow nodes | 9 |
| Script version | V3 |
| Content format | Shorts |
| Aspect ratio | 9:16 |
| Scene count | 4 |
| Asset requirements | 12 |
| Preserved review warnings | 8 |
| Estimated timeline | 45 seconds |
| Context and storyboard integrity | Passed |
| Mismatched version rejection | Passed |
| Controlled failure execution | 377 |
| Error-log linkage | Passed |

The controlled failure test produced no storyboard.
The two completed storyboard drafts were preserved.

At the MED-01 milestone, SYS-01 supported fourteen application run tables.
Previous error-handling SQL was preserved; a fresh live
regression of all previous integrations remains pending.

The generated storyboard remains an unverified draft.
Actual assets, licensing, visual accuracy and audio timing
have not been verified.

Separate human media review and production authorization
are required before actual media generation.
Rendering, automatic dispatch and publication remain unauthorized.

MED-01 is exported as:

`workflows/media/MED-01-storyboard-creation.json`

Keep the workflow inactive for manual execution.

## Authorized Image Draft Generation

MED-02 generates original static image drafts from an exact
human-approved storyboard asset scope.

Migration 022 introduces immutable image scope approval records.
Migration 023 introduces provider authorization, generation run
tracking, request reservations and validated image persistence.

The implemented provider is Cloudflare Workers AI using
`@cf/black-forest-labs/flux-1-schnell`.

The operator confirmed the Workers Free plan and available quota.
Authorization permits four requests with four diffusion steps each,
one request per approved asset, and no paid fallback or automatic retries.

| Verified property | Result |
|---|---|
| Successful live execution | 390 |
| Workflow nodes | 17 |
| Script version | V3 |
| Authorized image requests | 4 |
| Completed requests | 4 |
| Persisted images | 4 |
| Unique image hashes | 4 |
| Image format | JPEG |
| Dimensions | 1024 x 1024 |
| Total stored bytes | 1323854 |
| Database integrity | Passed |
| Full external image decoding | Passed |
| Review status | pending_review |
| Licensing status | pending_verification |

Generated images are stored as bounded BYTEA values in PostgreSQL
with SHA-256 fingerprints and verified request linkage.

Controlled failure executions 386 and 388 verified failure tracking
and correction of a stale published error-handler revision.
At the MED-02 milestone, SYS-01 supported fifteen run tables and image request tracking.

MED-02 remains a manual draft-generation workflow.
Provider billing was not independently audited.
Final visual review, output licensing, 9:16 composition and audio
timing verification remain pending.

Rendering, automatic dispatch and publication remain unauthorized.

Workflow export:

`workflows/media/MED-02-image-generation.json`

## Optional Stock Footage Candidate Collection

MED-03 evaluates the exact storyboard snapshot and checks whether
any asset requires stock footage. If none is required, the workflow
completes with the `not_required` outcome without searching
an external provider.

Migration `024_create_media_footage_collection.sql` implements
human search authorization, immutable request reservations,
24-hour response caching and candidate metadata validation.

The configured provider is Pixabay Free API.
Positive searches require an exact approved asset and query.
Fresh cached responses are reused instead of making another
external request.

| Verified property | Result |
|---|---|
| Successful manual execution | 394 |
| Controlled failure execution | 392 |
| Workflow nodes | 19 |
| Script version | V3 |
| Collection outcome | not_required |
| Storyboard scenes | 4 |
| Asset requirements | 12 |
| Preserved review warnings | 8 |
| Stock footage requirements | 0 |
| External search requests | 0 |
| Persisted footage candidates | 0 |
| Downloaded footage files | 0 |
| Context and count reconciliation | Passed |

Rollback-only synthetic tests verified positive search
response persistence, cache reuse, candidate linkage,
negative guards and run/request failure tracking.

Two synthetic completed requests shared a single cache
record. All synthetic database records were rolled back.
The original storyboard remained unchanged.

At the MED-03 milestone, SYS-01 supported sixteen application run tables and
two request tables.

MED-03 remains partially implemented within optional
candidate metadata collection. Actual Pixabay API search,
live provider response compatibility, footage selection,
licensing verification and download remain pending.

No paid usage, automatic retry, rendering, automatic dispatch
or publication is authorized by MED-03.

Workflow export:

`workflows/media/MED-03-footage-collection.json`

The workflow remains inactive for controlled manual execution.

## Local Narration Audio Draft Generation

MED-04 generates narration only from approved script and storyboard
snapshots with a separate human generation authorization.

The local Kokoro worker uses the Kokoro 82M v1.0 ONNX INT8 model,
the `af_heart` voice, English pronunciation and CPU inference.
It is deployed through the optional `compose.tts.yaml` profile.

Migration `025_create_media_voice_generation.sql` implements
immutable generation authorization, bounded sequential reservations,
one-time worker claims, audio persistence and lifecycle validation.

| Verified property | Result |
|---|---|
| Successful live n8n execution | 399 |
| Workflow nodes | 18 |
| Script version | V3 |
| Authorized narration requests | 4 |
| Completed narration requests | 4 |
| Generated WAV drafts | 4 |
| Audio format | PCM16 mono WAV, 24000 Hz |
| Estimated duration | 45.000 seconds |
| Measured duration | 47.319 seconds |
| Timing difference | +2.319 seconds |
| Total stored bytes | 2271472 |
| Total worker inference time | 128943 ms |
| Audio SHA-256 integrity | Passed |
| Independent full PCM decoding | Passed |
| Review status | pending_review |

The worker accepts authorized request identifiers rather than
arbitrary narration text. A dedicated database role claims each
request once and retrieves its approved narration snapshot.

Live generation was verified using four sequential requests.
Synthetic SQL and JavaScript tests, authentication rejection tests
and actual controlled failure handling also passed.

SYS-01 now supports seventeen application run tables and three
request tables, for twenty failure update targets.

The human reviewer listened to all four narration drafts and
reported a slight microphone-like ping artifact. Its source
remains unconfirmed. Audio quality approval, non-destructive
cleanup if required, pronunciation review, licensing and
scene-level timeline alignment remain pending.

No cloud narration API was used during live generation.
Local computation and its resource costs still apply.

No paid usage, automatic retries, voice cloning, rendering,
automatic dispatch or publication is authorized by MED-04.

Workflow export:

`workflows/media/MED-04-voice-generation.json`

Worker implementation:

`media_worker/tts/`

The worker is stopped after testing and the MED-04 workflow
remains inactive for controlled manual execution.

Phase 5 remains in progress. MED-05 through MED-08 remain planned.
