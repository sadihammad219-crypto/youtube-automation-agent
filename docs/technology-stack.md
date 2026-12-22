# Technology Stack

**Project:** YouTube Automation Agent
**Current Stage:** Phase 5 - Media Workflow Development
**Last Updated:** 2026-12-23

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
| Git and GitHub | Repository on GitHub | Version control and workflow history | Implemented |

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

Groq is the selected development provider.

Provider options were considered against the following criteria:

- Reasoning and writing quality.
- Structured output support.
- Tool calling capabilities.
- API pricing and quotas.
- Reliability and latency.
- Data handling policies.

### Selected AI Configuration

- Primary model: `openai/gpt-oss-120b`.
- Alternative model: `openai/gpt-oss-20b`.
- Development budget target: free-tier usage.
- Integration: OpenAI-compatible HTTP API.
- Authentication: n8n Bearer Auth credential.
- Response format: strict JSON Schema structured output.
- Automatic paid fallback: not enabled.

A structured-output smoke test completed successfully using 202 tokens.
AGT-01 successful runs recorded 1768 and 1695 total tokens respectively.
AGT-02 successful runs recorded 2120 and 2176 total tokens.
AGT-03 successful runs recorded 2684 and 2490 total tokens.
AGT-04 initial successful runs recorded 3120 and 2910 total tokens.
Revision-aware executions 226, 235 and 243 recorded 3063, 3287
and 3100 total tokens respectively.
SCR-04 recorded 2534 tokens for its successfully validated revision response.
Earlier rejected responses are excluded from this figure.

AGT-02 uses strict JSON Schema for research summaries, source assessments,
research gaps and editorial recommendations. Local validation rejects
empty or invalid source references before database persistence.

AGT-03 uses the same Groq integration for structured script generation with deterministic construction from typed narration and on-screen text units.
PostgreSQL stores human research approval decisions, approved report
snapshots and versioned script payloads. Local JavaScript validates
segment timing, claim-text matching and source references.
These checks do not establish factual accuracy or measured audio duration.

AGT-04 uses Groq structured output for revision-aware
supplied-evidence assessment of V1, V2 and V3 scripts.

The same workflow supports explicit original-script selection
or a matching revision UUID. PostgreSQL validates the text
selector before UUID conversion and stores the selected JSONB
script snapshot. JavaScript and PostgreSQL verify version identity
and report linkage throughout the assessment lifecycle.

Migration 014 supplies the revision foreign-key reference. Migrations 015 and 016 add separate human review records and parent-review linkage. No additional provider or paid service is required for this integration.
JavaScript validates claim references, registered claim coverage,
segment coverage and exact claim-text membership.
PostgreSQL preserves input snapshots, recalculates verdict counts
and verifies recommendation consistency before report persistence.

Repeated executions demonstrated variability in additional factual
claim detection. Independent factual verification remains pending.

Free-tier limits and model availability must be checked against the
actual provider account. No paid usage is authorized automatically.

The system uses provider-independent integration patterns where practical.
Token counts support usage tracking; they are not verified monetary costs.

Provider references:
- https://console.groq.com/docs/structured-outputs
- https://console.groq.com/docs/rate-limits
- https://console.groq.com/docs/api-reference

The n8n onboarding model connection is separate from the
AI credentials used by project workflows.


### SCR-04 Script Revision

| Component | Implementation |
|---|---|
| Orchestration | n8n |
| Provider | Groq |
| Model | openai/gpt-oss-120b |
| Prompt version | script_revision_v1 |
| Response format | Strict JSON Schema |
| Validation | JavaScript Code nodes |
| Persistence | PostgreSQL JSONB |
| Revision strategy | Targeted segment revision |
| Reconstruction | Deterministic segment merge |
| Version support | V1-to-V2 and human-directed V2-to-V3 Shorts drafts |
| Failure handling | SYS-01 Central Error Handler |

#### Revision Processing

- Reconcile findings across linked assessment reports.
- Validate research approval and source evidence snapshots.
- Restrict revision requests to affected segments.
- Preserve unchanged segments through application logic.
- Validate registered claim text and source references.
- Record normalization events and pacing warnings.
- Preserve revision history through separate version records.
- Verify saved payloads and completion metadata.

#### Observed Development Execution

| Metric | Result |
|---|---|
| n8n execution ID | 205 |
| Prompt tokens | 1914 |
| Completion tokens | 620 |
| Successful response tokens | 2534 |
| Original segments | 4 |
| Revised segments | 2 |
| Preserved segments | 2 |
| Linked assessment reports | 2 |
| Covered findings | 3 |
| Registered claims | 3 |
| Estimated narration duration | 45 seconds |
| Estimated speaking rate | 151 WPM |
| Pacing warnings | 2 |
| Normalization entries | 0 |

These measurements describe one development execution.
Production throughput, complete retry accounting and actual
recorded audio duration remain unverified.

The current implementation supports fresh V2/V3 assessment through AGT-04. V3 supplied-evidence human fact-check approval has been recorded separately. APR-02 implements separate editorial approval and creative planning eligibility. AGT-05 implements manual approval-gated creative planning. AGT-06 implements manual SEO metadata preparation. Independent source verification and subsequent production execution remain outstanding.

## 7. Research and Trend Discovery

### Implemented: YouTube Data API v3

RES-02 uses the YouTube Data API v3:
- `search.list` retrieves video search results using a query,
  region, language, order and maximum result count.
- `videos.list` retrieves video snippet, statistics and content details.
- Normalized evidence is stored in `youtube_agent_app`.
- Research runs record their profile UUID, configuration, execution ID and lifecycle.

The API's approximate `totalResults` value is stored as a result-count
estimate. It must not be interpreted as monthly keyword search volume.

### Implemented: RES-03 Trend Discovery
- Searches recent videos using `search.list` with a configurable query,
  region, language hint and lookback period.
- Retrieves video statistics and content details using `videos.list`.
- Stores per-run video snapshots in PostgreSQL.
- Associates runs with the channel profile and preserves raw public statistics.
- Derived metrics and topic-signal aggregation are inactive.
- Tracks research-run status and integrates with SYS-01 error handling.

Limitations: RES-03 currently processes only the first search-results page.
`relevanceLanguage` is not a strict language filter. The API result count
is not search volume. Automated API data refresh and retention enforcement
remain pending.

### Implemented: RES-04 Competitor Analysis
- Uses channels.list for public channel statistics.
- Uses playlistItems.list for recent uploads.
- Uses videos.list for video metadata and statistics.
- Stores PostgreSQL snapshots using parameterized upserts.
- Batches video IDs and verifies completion counts.
- Integrates with SYS-01 failure handling.

### Implemented: RES-05 Topic Scoring
- n8n JavaScript Code node for weighted editorial scoring.
- Versioned `editorial_v1` rubric and deterministic ranking.
- PostgreSQL persistence and completion verification.
- Parameterized SQL and centralized failure handling.
- Independent editorial assessments, not derived YouTube metrics.

### Implemented: RES-06 Research Brief
- n8n JavaScript Code node for structured brief assembly.
- PostgreSQL JSONB storage for versioned research briefs.
- Curated source evidence with claims and limitations.
- Full payload and evidence-count verification.
- Centralized failure handling and pending review status.

### Planned
- Automated candidate generation.
- Automated research and additional source integrations.

## 8. Media Generation

MED-01 provides deterministic storyboard draft construction using n8n, PostgreSQL and JavaScript. MED-02 integrates Cloudflare Workers AI for explicitly authorized original static image drafts. MED-03 configures Pixabay for conditional footage candidate metadata collection, with a verified no-footage path and synthetic search/cache testing. MED-04 integrates local CPU-based Kokoro TTS for explicitly authorized narration drafts.

The following media services are implemented or planned:

| Component | Candidate | Status |
|---|---|---|
| Image generation | Cloudflare Workers AI with FLUX.1 schnell | Implemented and Tested — Draft scope |
| Voice generation | Local Kokoro ONNX INT8 | Implemented and Tested — Draft scope |
| Stock footage | Pixabay Free API | Configured; no-footage and synthetic metadata tests passed; live search pending |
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

The local Kokoro narration worker is implemented. The separate video rendering worker remains planned.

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

### YouTube Data API v3

Public channel and video research is configured for RES-02 through RES-04 using an API key stored in n8n credentials. OAuth 2.0 authorization for channel management and publishing remains planned.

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

Live YouTube Analytics integration has not been implemented. AGT-07 provides a verified synthetic-only analytics validation foundation.

## 13. Version Control

### Planned Technology: Git and GitHub

Responsibilities:
- Maintain source code history.
- Version-control n8n workflow exports.
- Track documentation changes.
- Review project changes.
- Maintain a reproducible project structure.

The Git repository is initialized and hosted on GitHub. Production workflow exports and project documentation are version-controlled.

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
| AI provider | Groq with GPT-OSS 120B | Implemented and Tested |
| Research APIs | YouTube Data API v3 | Implemented for RES-02, RES-03 and RES-04 |
| Image provider | Cloudflare Workers AI | Implemented and Tested |
| Voice provider | Local Kokoro ONNX INT8 | Implemented and Tested — Draft scope |
| Rendering | FFmpeg preferred | Planned |
| Media storage | PostgreSQL BYTEA for drafts; S3-compatible production storage | Partially Implemented |
| Publishing | YouTube Data API v3 | Planned |
| Analytics validation | PostgreSQL, JavaScript and Groq | Synthetic-tested only |
| Live analytics | YouTube Analytics API | Planned |
| Version control | Git and GitHub | Implemented |

## 16. Technology Governance

- Pin tested dependency and container versions.
- Avoid unverified latest-version deployments.
- Review provider pricing and quotas before integration.
- Keep credentials outside source code.
- Test integrations before production use.
- Document technology changes and their rationale.
- Avoid introducing infrastructure without a clear requirement.

## 17. Status

The automation and application database infrastructure is running. RES-01,
RES-02, RES-03, RES-04, RES-05, RES-06, AGT-01, AGT-02, AGT-03, AGT-04, AGT-05, AGT-06, SCR-01, SCR-02, SCR-03, SCR-04, APR-02, MED-01, MED-02, MED-04 and SYS-01 have been implemented and tested.
Successful and controlled failure paths have been verified for
keyword, trend, competitor research, topic scoring, research briefs, supervisor planning, research agent analysis, scriptwriter execution, evidence assessment, script revision, creative planning and SEO metadata preparation.

AGT-07 is partially implemented and tested with synthetic fixtures.
MED-03 is partially implemented and tested within the conditional footage metadata collection scope.
Automated source discovery, live analytics integration, automatic task dispatch,
stale-run recovery, remaining media generation,
rendering and publishing remain planned implementation work.

## Human Review and V3 Integration Technologies

| Component | Implementation |
|---|---|
| Orchestration | n8n |
| LLM provider | Groq |
| Model | openai/gpt-oss-120b |
| Structured output | Strict JSON Schema |
| Validation | JavaScript |
| Persistence | PostgreSQL JSONB |
| Human review | Administrator-recorded decisions |
| Review integrity | Deferred constraint triggers |
| Access control | SELECT-only application permissions |
| Version support | V1, V2 and V3 |

Observed successful provider responses:

| Workflow | Execution | Prompt tokens | Completion tokens | Total |
|---|---|---|---|---|
| SCR-04 V3 revision | 253 | 2001 | 648 | 2649 |
| AGT-04 V3 reassessment | 264 | 1905 | 1171 | 3076 |

These token totals exclude rejected responses and retries.
Complete retry accounting, production throughput and recorded
audio duration remain unverified.


## Script Approval Technologies

| Component | Implementation |
|---|---|
| Orchestration | n8n manual workflow |
| Approval storage | PostgreSQL |
| Snapshot storage | JSONB |
| Integrity validation | PostgreSQL trigger |
| Candidate eligibility | PostgreSQL security-invoker views |
| Gate validation | JavaScript |
| Application permissions | SELECT-only |
| Human decision persistence | Administrator transaction |
| External API calls | None |
| Approval scope | Creative planning only |

Migration 017 introduces the script approval database objects.
APR-02 requires no additional provider, API key or LLM token usage.

Pre-approval and post-approval tests passed for the selected V3 script.
Actual audio timing and independent source verification remain
outside the tested implementation.


## Creative Agent Technologies

| Component | Implementation |
|---|---|
| Orchestration | n8n manual workflow |
| LLM provider | Groq |
| Model | openai/gpt-oss-120b |
| Response format | Strict JSON Schema |
| Input authorization | PostgreSQL security-invoker approval view |
| Run and plan storage | PostgreSQL JSONB |
| Snapshot integrity | PostgreSQL validation triggers |
| Script preservation | Deterministic JavaScript reconstruction |
| Application access | Restricted run metadata updates |
| Storyboard format | Vertical 9:16 Shorts |
| Media generation | Outside AGT-05 scope |

Migration 018 provides the Creative Agent database foundation.

Execution 277 persisted four storyboard scenes and twelve proposed
asset requirements using 1794 prompt tokens, 1903 completion tokens
and 3697 total tokens.

Eight review warnings and sixteen normalization entries were recorded.
Model licensing assertions were not treated as verified facts.

Controlled failure execution 285 verified matching error-log linkage.
No additional creative or media provider was integrated.

Actual images, recording, rendering and asset-rights verification
remain planned.


## SEO Agent Technologies

| Component | Implementation |
|---|---|
| Orchestration | n8n manual workflow |
| LLM provider | Groq |
| Model | openai/gpt-oss-120b |
| Response format | Strict JSON Schema |
| Eligibility | PostgreSQL security-invoker view |
| Draft storage | PostgreSQL JSONB |
| Snapshot validation | PostgreSQL triggers |
| Metadata validation | JavaScript and database safeguards |
| Source attribution | Deterministic URL from approved evidence |
| SEO metrics | Not independently verified |
| External SEO API | Not integrated |
| Approval scope | Draft SEO planning only |

Migration 019 provides the SEO Agent database foundation.

Execution 290 used 1655 prompt tokens and 460 completion tokens,
with 2115 total tokens.

Twelve tags, two alternative titles, three hashtags, one title
normalization and five review warnings were persisted.

Controlled failure execution 298 verified matching error-log linkage.
The existing Groq credential is reused; no additional SEO provider
or API credential was introduced.

Search volume, competition, ranking, CTR and production performance
remain unverified. Metadata and creative plans require human review.

## Analytics Agent Technologies

| Component | Implementation |
|---|---|
| Orchestration | n8n manual workflow |
| LLM provider | Groq |
| Model | openai/gpt-oss-120b |
| Response format | Structured JSON Schema |
| Input data | Administrator-created synthetic fixtures |
| Numeric metrics | Deterministic PostgreSQL calculations |
| Reconciliation | JavaScript and database safeguards |
| Input and report storage | PostgreSQL JSONB |
| Integrity validation | PostgreSQL triggers |
| Error handling | SYS-01, thirteen run tables |
| Live data provider | Not integrated |
| Production authorization | Blocked |

Migration 020 provides the synthetic analytics database foundation.

Execution 301 used 1340 prompt tokens and 699 completion tokens,
with 2039 total tokens.

Four records, four findings, three test-only recommendations,
nine normalization entries and seven review warnings were persisted.

Separate controlled failure execution 311 verified matching error-log
linkage. AGT-07's own failure path remains untested.

No new external API provider was introduced. The existing Groq
credential is reused.

No live channel performance or growth experiment has been verified.


## Script Generation Orchestration Technologies

| Component | Implementation |
|---|---|
| Parent workflow | SCR-01 |
| Reusable child workflow | AGT-03 |
| Invocation | n8n Execute Sub-workflow |
| Child entry point | Execute Sub-workflow Trigger |
| Execution mode | Synchronous |
| Input validation | JavaScript |
| AI provider | Groq |
| Model | openai/gpt-oss-120b |
| Structured response | Strict JSON Schema |
| Claim construction | Deterministic JavaScript |
| Draft persistence | PostgreSQL JSONB |
| Run tracking | Existing scriptwriter_agent_runs |
| Error handling | Existing SYS-01 |
| Additional migration | None |
| Automatic dispatch | Not authorized |

Successful child execution 324 used 2190 total tokens.
The full SCR-01 regression through parent execution 326
used 2258 total tokens for the child generation response.

The model produces structured factual and non-factual text units.
JavaScript constructs exact claim records from those units.

The stored scriptwriter_v1 payload and existing database
schema remain unchanged.

No additional API key, provider or rendering service is required
for SCR-01.

Factual accuracy, complete claim classification and measured
narration timing remain outside the verified structural contract.


## Standalone Script Validation Technologies

| Component | Implementation |
|---|---|
| Workflow | SCR-02 |
| Orchestration | n8n manual or synchronous sub-workflow execution |
| Database operation | Parameterized SELECT |
| Script storage | Existing PostgreSQL JSONB payloads |
| Version validation | SQL and JavaScript |
| Source verification scope | Stored evidence integrity |
| Structural checks | Deterministic JavaScript |
| Claim membership | Exact text with audited revision compatibility |
| Pacing estimation | Deterministic word-count calculation |
| Validation output | n8n execution result |
| Error handling | Existing SYS-01 reference |
| Additional migration | None |
| LLM API calls | None |
| Automatic dispatch | Disabled |

SCR-02 performs no new model inference.

The validator recalculates segment and claim relationships,
checks original evidence integrity and reconciles narration
metrics against stored script metadata.

Successful V1, V2 and V3 executions verified four segments
and three source records per version.

The overall estimated narration speeds were 127, 151 and
135 WPM respectively.

Factual correctness, actual speech duration and completeness
of factual claim identification are outside the verified
structural contract.

No additional paid service, API key or database schema
change is required.

## Snapshot-Bound Fact-Checking Technologies

| Component | Implementation |
|---|---|
| Parent workflow | SCR-03 |
| Structural validation | SCR-02 |
| Evidence assessment | AGT-04 |
| Orchestration | n8n synchronous sub-workflows |
| Input contract | Typed fields and JavaScript validation |
| Snapshot storage | Existing PostgreSQL JSONB |
| Fingerprint | PostgreSQL SHA-256 over UTF-8 JSONB text |
| Assessment provider | Groq |
| Model | openai/gpt-oss-120b |
| Report persistence | Existing fact_check_agent_reports |
| Run tracking | Existing fact_check_agent_runs |
| Error handling | Existing SYS-01 |
| Additional migration | None |
| Automatic dispatch | Not authorized |

SCR-02 and SCR-03 do not independently invoke an LLM.
AGT-04 owns evidence-assessment inference and report persistence.

| Execution | Script version | Prompt tokens | Completion tokens | Total tokens |
|---|---:|---:|---:|---:|
| 355 | 1 | 2127 | 1498 | 3625 |
| 366 | 2 | 1917 | 1349 | 3266 |

Successful orchestration reconciled stored script fingerprints,
registered claim counts and assessment results.

An incorrect fingerprint was rejected without creating an
additional application run or report.

No additional provider, API key or database migration is required.
Independent source verification and actual audio timing remain
outside the verified implementation.


## Storyboard Creation Technologies

| Component | Implementation |
|---|---|
| Orchestration | n8n manual nine-node workflow |
| Eligibility | PostgreSQL security-invoker view |
| Context storage | PostgreSQL JSONB |
| Manifest construction | Deterministic PostgreSQL and JavaScript |
| Scene timeline | Integer milliseconds |
| Persistence | PostgreSQL storyboard run and draft tables |
| Integrity enforcement | PostgreSQL validation triggers |
| Configuration | Typed fields and portable UUID placeholders |
| Database access | Restricted PostgreSQL application role |
| Additional LLM calls | None |
| External media API calls | None |
| Failure handling | SYS-01; fourteen run tables at MED-01 milestone |
| Current output | Unverified storyboard draft |
| Media production authorization | Blocked |

Migration 021 provides the storyboard planning foundation.

The tested V3 storyboard includes four timed scenes and twelve
planned asset requirements, with eight preserved review warnings.

No additional provider dependency or LLM token usage is introduced
by MED-01. The storyboard itself contains no generated media files.

At the MED-01 milestone, remaining visual assets, licensed footage retrieval, voice synthesis,
audio timing validation, subtitle synchronization and rendering
remain future implementation work.

Provider selection must consider cost, reliability, licensing,
commercial usage terms and automation compatibility.

## MED-02 Image Generation Technologies

| Component | Implementation |
|---|---|
| Orchestration | n8n manual seventeen-node workflow |
| Image provider | Cloudflare Workers AI |
| Model | @cf/black-forest-labs/flux-1-schnell |
| Authentication | n8n-managed Bearer Auth |
| Billing policy | Workers Free, human-attested |
| Request policy | Four requests, one per authorized asset |
| Diffusion steps | Four |
| Processing | Sequential request loop |
| Response validation | JavaScript |
| Approval integrity | PostgreSQL immutable snapshots and triggers |
| Draft image storage | PostgreSQL BYTEA |
| File integrity | PostgreSQL SHA-256 and byte-count checks |
| External image verification | Python Pillow through uv |
| Verified image format | JPEG |
| Verified image dimensions | 1024 x 1024 |
| Failure handling | SYS-01, fifteen run tables and request tracking at MED-02 milestone |
| Automatic retries | Disabled |
| Production rendering | Not authorized |

The cloud image provider avoids the need for a local GPU-based
image generation stack within the tested development scope.

Migration 022 introduces human image scope approval.
Migration 023 introduces generation authorization and persistence.

Execution 390 verified four unique images and complete request
reconciliation. All extracted files passed full image decoding.

The model catalog and inference response were verified.
The free billing plan was human-attested, not independently audited.

Provider documentation:

- https://developers.cloudflare.com/workers-ai/models/flux-1-schnell/
- https://developers.cloudflare.com/workers-ai/platform/pricing/

Generated images are draft artifacts. Output-specific licensing,
final visual review and production composition remain pending.

PostgreSQL BYTEA is the current bounded draft storage solution.
Production object storage and artifact retention remain planned.

## MED-03 Footage Collection Technologies

| Component | Implementation |
|---|---|
| Orchestration | n8n manual nineteen-node workflow |
| Provider configured | Pixabay Free API |
| Authentication | n8n-managed Query Auth |
| Endpoint | https://pixabay.com/api/videos/ |
| Search policy | pixabay_video_search_v1 |
| Result limit | Five candidates |
| Cache | PostgreSQL JSONB response snapshots |
| Cache lifetime | 24 hours |
| Context integrity | PostgreSQL immutable snapshots |
| Authorization | Human-only database records |
| Request integrity | PostgreSQL constraints and triggers |
| Response validation | JavaScript and database validation |
| Candidate metadata | PostgreSQL derived view |
| HTTP timeout | 30000 milliseconds |
| Automatic retries | Disabled |
| Failure handling at MED-03 milestone | SYS-01, sixteen run tables and two request tables |
| Actual footage storage | Not implemented |
| Production rendering | Not authorized |

Migration 024 extends the existing PostgreSQL application
database without introducing a separate cache service
or a new LLM dependency.

The configured Pixabay integration collects candidate
metadata only when the storyboard and search authorization
permit it.

Cache reuse reduces unnecessary provider requests.
The recorded V3 storyboard required no stock footage.

Execution 394 completed without an external API call.
Synthetic integration verified two requests sharing one
response cache, and all synthetic records were rolled back.

Provider documentation for future authorized search work:

- https://pixabay.com/api/docs/
- https://pixabay.com/service/license-summary/
- https://pixabay.com/service/terms/

Actual API connectivity and live provider response compatibility
remain untested. Provider-side usage and licensing rights are
not independently verified.

Video downloading, media-file validation, production storage,
subtitles and final rendering remain separate implementation work.
Local narration draft synthesis is implemented through MED-04.


## MED-04 Voice Generation Technologies

| Component | Implementation |
|---|---|
| Orchestration | n8n manual eighteen-node workflow |
| TTS provider | Local Kokoro |
| Model | Kokoro 82M v1.0 ONNX INT8 |
| Kokoro runtime | kokoro-onnx 0.6.1 |
| ONNX runtime | CPUExecutionProvider, onnxruntime 1.32.0 |
| Python runtime | Python 3.12 |
| Voice | af_heart |
| Language | en-us |
| Speech speed | 1.0 |
| Audio format | Mono PCM16 WAV, 24000 Hz |
| Worker API | FastAPI and Uvicorn |
| Database access | psycopg, dedicated restricted worker role |
| Audio validation | wave, SoundFile, NumPy and PostgreSQL |
| Deployment | Optional Docker Compose TTS profile |
| CPU limit | Two CPU cores |
| Memory limit | 2 GiB |
| Worker authentication | n8n-managed Bearer Auth |
| Request claim | Restricted PostgreSQL security-definer function |
| Audio draft storage | Bounded PostgreSQL BYTEA |
| Integrity | SHA-256 and canonical WAV metadata checks |
| Failure handling | SYS-01, seventeen run tables and three request tables |
| Automatic retries | Disabled |
| Production rendering | Not authorized |

The local model was selected to avoid dependence on a paid
cloud narration service and to support the available CPU-only
development hardware. Inference still consumes local computing
resources.

Pinned Python dependencies are recorded in
`media_worker/tts/requirements.txt`. Model and voice artifact
fingerprints are validated before the worker is ready.

Execution 399 generated four narration WAV drafts using CPU
inference. Total measured duration was 47319 milliseconds,
with 128943 milliseconds of cumulative inference time.

Independent PCM decoding verified the extracted audio files.

The human reviewer reported a slight microphone-like ping
artifact. Its source remains unconfirmed, and audio cleanup,
pronunciation review, licensing and timeline alignment remain
pending.

No production storage, subtitle generation, final rendering or
publication authorization is established by MED-04.
