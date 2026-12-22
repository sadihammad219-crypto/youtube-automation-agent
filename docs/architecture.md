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
| Local narration inference | Dockerized Kokoro ONNX CPU worker | Implemented and tested; stopped when idle |
| Git version control | Git and GitHub | Initialized; production workflow exports version-controlled |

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
    S --> RA["Research Agent"]
    RA --> RR{"Research Approval"}
    RR -->|Approved| SG["SCR-01 Script Generation"]
    SG --> SC["AGT-03 Scriptwriter Agent"]
    RR -->|Revision| RA
    SC --> FO["SCR-03 Fact-checking Orchestration"]
    FO --> SV["SCR-02 Script Validation"]
    SV --> FC["AGT-04 Evidence Assessment"]
    FC --> FA{"Human Fact-check Review"}
    SR["SCR-04 Script Revision"] -->|Reassess selected version| FO
    FA -->|Approved| A{"Script Approval"}
    FA -->|Revision| SR
    A -->|Creative planning only| CP["AGT-05 Creative Planning"]
    CP --> SB["MED-01 Storyboard Draft"]
    SB --> IS{"Human Image Scope Approval"}
    IS -->|Approved scope| IA{"Provider and Request Authorization"}
    IA -->|Authorized| IG["MED-02 Static Image Drafts"]
    IG --> MA{"Future Production Media Review"}
    SB --> FS{"Stock Footage Required?"}
    FS -->|No| FN["MED-03 Not Required"]
    FS -->|Yes| FSA{"Human Search Authorization"}
    FSA -->|Authorized| FM["MED-03 Candidate Metadata"]
    FN --> MA
    FM --> MA
    SB --> VA{"Human Narration Generation Authorization"}
    VA -->|Authorized| VG["MED-04 Local Narration Drafts"]
    VG --> MA
    MA -->|Separately authorized| M["Media Production"]
    MA -->|Revision required| CP
    A -->|Revision| SR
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

The AI layer consists of a Supervisor Agent and specialist agents.
AGT-01 is implemented and tested for draft task planning. AGT-02 is
implemented and tested for manual research analysis. AGT-03 is
implemented and tested for approved-research draft script generation through manual and sub-workflow execution. SCR-01 provides synchronous script generation orchestration.
AGT-04 is implemented and tested for revision-aware supplied-evidence assessment of original and revised scripts. SCR-03 invokes SCR-02 and AGT-04 synchronously with script snapshot binding.
SCR-04 supports tested V1-to-V2 and human-review-directed V2-to-V3 Shorts revision.

The current implementation uses Groq and the GPT-OSS 120B model
through an n8n HTTP Request node with strict JSON Schema output.
Validated task plans are persisted in PostgreSQL with response and
token metadata. n8n assigns task dependencies and approval requirements.

Current manually executed sequence:

    RES-06 Research Brief
        -> AGT-01 Supervisor Agent
        -> Validate and persist draft task plan
        -> AGT-02 manual research analysis
        -> Persist unverified research report
        -> Explicit human research-report approval
        -> Verify approved research snapshot
        -> SCR-01 manual script generation orchestration
        -> AGT-03 synchronous sub-workflow execution
        -> Validate and persist unverified draft script
        -> SCR-03 manual fact-checking orchestration
        -> SCR-02 synchronous read-only structural validation
        -> Verify script identity and SHA-256 fingerprint
        -> AGT-04 synchronous snapshot-bound evidence assessment
        -> Validate claim coverage and evidence references
        -> Recalculate verdict counts and recommendation
        -> Persist unverified assessment report
        -> SCR-04 manual targeted script revision
        -> Validate and persist version 2 draft
        -> SCR-03 snapshot-bound version 2 reassessment
        -> Validate revision-specific report and persist assessment
        -> Recorded V2 human revision-required decision
        -> SCR-04 human-directed V3 revision
        -> AGT-04 manual V3 reassessment
        -> Recorded V3 supplied-evidence human fact-check approval
        -> APR-02 separate human editorial approval
        -> Verify exact approved script and review snapshots
        -> Creative planning eligibility confirmed
        -> AGT-05 manual creative planning
        -> Validate and persist storyboard and asset requirements
        -> Unverified creative draft pending human review
        -> AGT-06 manual SEO metadata preparation
        -> Pending metadata review

Separate manual storyboard planning path:

    Approved script and completed AGT-05 creative plan
        -> MED-01 approval-context validation
        -> Deterministic storyboard manifest construction
        -> Persist immutable storyboard draft
        -> Verify timeline and asset reference integrity
        -> Pending human storyboard review
        -> Separate human image draft scope approval
        -> Separate provider and bounded request authorization
        -> MED-02 manual static image draft generation
        -> Reserve each authorized image request
        -> Validate and persist generated image
        -> Reconcile completed image batch
        -> Pending visual and licensing review
        -> Future production media authorization

Separate manual footage candidate collection path:

    Completed immutable storyboard draft
        -> MED-03 eligibility and footage scope validation
        -> No footage required: complete without API calls
        -> Footage required: verify exact human search authorization
        -> Reserve authorized search request
        -> Reuse fresh cache or request provider metadata
        -> Validate and persist response metadata
        -> Reconcile request, cache and candidate records
        -> Pending human footage and licensing review
        -> Future separate footage selection and download authorization

Separate manual narration generation path:

    Completed immutable storyboard draft
        -> Verify exact approved narration manifest
        -> Separate human narration generation authorization
        -> MED-04 manual voice generation
        -> Create snapshot-bound generation run
        -> Reserve one authorized narration request
        -> Authenticate to local Kokoro worker
        -> Worker claims request and loads approved narration
        -> Generate and validate PCM WAV audio
        -> Verify hash and persist immutable audio bytes
        -> Complete and reconcile each request
        -> Reconcile the complete narration batch
        -> Pending human audio and licensing review
        -> Future timeline alignment and production authorization

The research and fact-check approval requirements are represented
in the plan. AGT-03 enforces the recorded research approval gate.
APR-02 verifies recorded human fact-check and editorial approval
before allowing creative planning eligibility.
AGT-05 supports manual creative planning from approved context. AGT-06 prepares metadata drafts from eligible script and creative dependency snapshots. Automatic specialist-agent dispatch remains planned.
AGT-02 uses the selected supervisor plan and original research brief.
Its structured report preserves original source evidence separately
from generated interpretations and identifies gaps and recommendations.
Reference validation does not establish factual correctness.
AGT-03 uses original curated source evidence and a separately recorded
human research-report approval. The approved snapshot must match the
current report. The script is validated for structure, timing and source
references, but remains factually unverified and pending human review.
AGT-04 receives a snapshot of the selected draft script and
the original curated research evidence. It assesses registered
claims and examines narration and on-screen text for additional
factual assertions.

#### Revision-aware evidence assessment

- The `original` selector explicitly selects version 1.
- A matching revision UUID selects a separately stored V2 or V3.
- Invalid revision selectors are rejected without falling back to
  the original script.
- The selected script snapshot, upstream research approval and
  immutable evidence fields are validated.
- Revision identity and version metadata are carried through
  request construction, report validation, database persistence
  and final completion verification.
- Existing scripts, revisions and assessment history are preserved.
- V1/V2 execution and revision-aware error handling were verified before V3 integration.
- Stepwise V3 execution and human review lineage verification passed.

Reassessment remains manually initiated. The current implementation
does not automatically create further script revisions or dispatch
downstream agents.

The assessment supports five verdict categories:

- supported
- partially_supported
- unsupported
- contradicted
- not_verifiable

JavaScript and PostgreSQL independently calculate verdict counts
and reconcile the resulting recommendation.

Possible recommendations are:

- ready_for_human_review
- revision_required
- additional_research_required

The assessment scope is supplied_evidence_only. Source documents
are not independently retrieved. Model-generated verdicts can
contain semantic inconsistencies and incomplete claim detection.
Human review and explicit downstream approval remain required.

AGT-07 is partially implemented and tested using synthetic analytics fixtures. Its intended live post-publication analytics role remains pending.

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

MED-01 implements deterministic storyboard draft construction from approved script and creative plan snapshots.

MED-02 implements separately authorized original static image draft
generation through Cloudflare Workers AI.

MED-03 implements conditional stock footage candidate metadata
collection with human search authorization and response caching.
The no-footage path is execution-tested; positive search and cache
reuse are synthetic-tested. Live provider integration remains pending.

MED-04 implements separately authorized local Kokoro narration draft generation with one-time worker claims, WAV integrity validation and verified batch persistence.

The following production capabilities remain planned:

- Verify live footage search, select licensed footage, authorize downloads and prepare remaining visual assets.
- Verify and compose generated image drafts for the target aspect ratio.
- Complete narration quality review, cleanup, licensing and timeline alignment.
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


### Script Revision Workflow (SCR-04)

SCR-04 accepts eligible original or revised Shorts scripts and linked
assessment reports. It supports V1-to-V2 and human-review-directed
V2-to-V3 drafts.

#### Input and Evidence Integrity

- Validates the approved research-report snapshot.
- Checks original script and channel-profile lineage.
- Captures the selected input script and linked assessment snapshots.
- Requires completed fact-check runs matching the input script.
- Preserves original curated evidence and source limitations.
- Reconciles findings across multiple assessment reports.

#### Targeted Revision

The workflow identifies segments requiring editorial changes
and sends the selected segments, evidence and findings to Groq
using strict structured JSON output.

The model receives instructions to preserve factual uncertainty,
avoid unsupported frequency wording, remove unsupported causal
explanations and register factual statements against supplied
source evidence.

The application reconstructs the complete script using the
original snapshot for unchanged segments. Original segment order,
duration and timing boundaries are retained.

#### Validation and Persistence

- Validates segment identifiers and revision coverage.
- Rejects unauthorized changes to preserved segments.
- Checks claim text and source-reference membership.
- Records permitted Unicode normalization events.
- Rebuilds claim identifiers with pending fact-check status.
- Calculates narration word counts and estimated speaking pace.
- Records pacing warnings for editorial review.
- Validates change-log coverage against revision findings.
- Stores a separate revision without replacing the original script.
- Reconciles persisted JSON payloads and completion metadata.

#### Revision Lifecycle

The current implementation supports V1-to-V2 and V2-to-V3 revision. V3 requires an exact previous-script snapshot and a recorded human revision-required decision.

The database enforces unique version numbers per original
script and preserves linked assessment snapshots.

A completed revision remains an unverified draft requiring
fresh factual assessment and human review.

The workflow cannot approve its own revisions, dispatch
downstream production agents or authorize publication.

#### Failure Handling

SYS-01 Central Error Handler records workflow failures and
updates matching running revision records using the n8n
execution identifier.

A controlled failure verified error-log linkage, failed-stage
recording and preservation of the existing completed revision.

## 6. Database Architecture

The project uses a separate logical application database:
`youtube_agent_app`. It is isolated from n8n's internal application
database.

Implemented application tables:
- `public.channel_profiles` — channel configuration.
- `public.keyword_research_runs` — keyword research configuration,
  execution tracking and lifecycle status.
- `public.keyword_video_evidence` — normalized YouTube video metadata,
  statistics and tags associated with a research run.
- `public.workflow_error_logs` — shared workflow error records.
- `public.trend_discovery_runs` — trend discovery configuration and lifecycle.
- `public.trend_video_snapshots` — normalized video metrics captured per run.
- `public.trend_topic_signals` — legacy topic-signal storage; inactive.

- `public.competitor_channels` — profile-specific competitor registry.
- `public.competitor_analysis_runs` — competitor analysis lifecycle.
- `public.competitor_channel_snapshots` — public channel statistics.
- `public.competitor_video_snapshots` — recent uploaded video evidence.

- `public.topic_candidates` — independently assessed editorial topics.
- `public.topic_scoring_runs` — scoring configuration and lifecycle.
- `public.topic_scores` — per-run scores and rankings.

- `public.topic_research_sources` — curated factual source evidence.
- `public.research_brief_runs` — research brief lifecycle and execution tracking.
- `public.research_briefs` — versioned structured research brief snapshots.

- `public.supervisor_agent_runs` — supervisor lifecycle, provider and token metadata.
- `public.supervisor_agent_plans` — validated versioned draft task plans.

- `public.research_agent_runs` — research execution lifecycle, provider and token metadata.
- `public.research_agent_reports` — versioned research reports and review status.

- `public.research_agent_report_reviews` — human review decisions, notes and approved research snapshots.
- `public.scriptwriter_agent_runs` — approval-linked scriptwriter lifecycle and provider metadata.
- `public.scriptwriter_agent_scripts` — versioned draft scripts, timed segments and source-linked claims.

- `public.fact_check_agent_runs` — fact-check lifecycle, script snapshots and provider metadata.
- `public.fact_check_agent_reports` — structured assessments, verdict counts, recommendations and review status.

- `public.script_revision_runs` — revision lifecycle, original script snapshots and provider metadata.
- `public.script_revision_reports` — linked fact-check reports and preserved assessment snapshots.
- `public.script_revisions` — versioned script payloads, change history and review restrictions.

Migration 014 introduces an optional revision reference
on `public.fact_check_agent_runs` for revision-aware assessment.
Original script assessments retain a null revision reference;
revised assessments reference the matching versioned script.

- `public.script_fact_check_reviews` — human decisions and reviewed script snapshots.
- `public.script_fact_check_review_reports` — linked AI report snapshots.

- `public.script_approval_decisions` — version-specific human editorial approval.
- `public.creative_agent_runs` — approval-gated creative planning lifecycle.
- `public.creative_agent_plans` — structured storyboard and asset requirement drafts.
- `public.seo_agent_runs` — SEO planning lifecycle.
- `public.seo_agent_metadata` — source-linked SEO metadata drafts.
- `public.analytics_agent_input_snapshots` — administrator-created synthetic fixtures.
- `public.analytics_agent_runs` — synthetic analytics execution lifecycle.
- `public.analytics_agent_reports` — structured test-only reports.
- `public.media_storyboard_runs` — storyboard planning execution lifecycle.
- `public.media_storyboards` — immutable deterministic storyboard drafts.
- `public.media_image_scope_approvals` — immutable human image draft scope decisions.
- `public.media_image_generation_authorizations` — provider and bounded request authorization.
- `public.media_image_generation_runs` — authorized generation lifecycle.
- `public.media_image_generation_requests` — individual asset request reservations.
- `public.media_generated_images` — validated image bytes and integrity metadata.

Implemented eligibility views include:

- `public.script_approval_candidates`
- `public.script_creative_approval_gate`
- `public.creative_agent_eligible_context`
- `public.seo_agent_eligible_context`
- `public.analytics_agent_eligible_context`
- `public.media_storyboard_eligible_context`
- `public.media_image_scope_candidates`
- `public.media_image_scope_approved_context`
- `public.media_image_generation_scope_candidates`
- `public.media_image_generation_eligible_context`
- `public.media_image_request_candidates`

Migrations 001–023 define the currently implemented application schema.
Independent verification, remaining media production, downstream approvals,
publishing and live analytics entities remain planned.

The application role `youtube_app` uses explicitly granted table and
column permissions. n8n's internal role and application data access
must remain separate.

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

Human approval is required at five important stages:

1. Topic approval.
2. Research-report approval before script generation.
3. Separate human fact-check and editorial script approvals after evidence assessment.
4. Final video approval.
5. Publishing approval.

The research-report approval gate is implemented in AGT-03.
AGT-04 produces evidence assessment reports with pending review
status. It cannot authorize downstream execution or publication.
A completed assessment requires a separate human approval decision
before subsequent production stages.

SCR-04 may produce a revised draft from eligible assessment
findings. Revision completion does not grant factual approval.

Every revised script requires fresh assessment and explicit
human approval before downstream production can proceed.

Revision-aware AGT-04 execution is implemented and tested.
Separate human fact-check review records are implemented; V3 has a recorded supplied-evidence approval.
Review decisions are recorded with an identifier, notes, timestamp
and an immutable-in-workflow report snapshot. The application role
can read review records but cannot create or modify them.
APR-02 implements the separate editorial approval gate through
Migration 017.

The approval decision is linked to the exact script version,
human fact-check review snapshot and reviewed report identifiers.

The n8n application role can query approval candidates, decisions
and the creative planning gate, but cannot write approval records.

APR-02 performs no external API requests and creates no agent runs.

An approved decision authorizes creative planning eligibility only.
AGT-05 enforces the gate at run creation, context loading, plan persistence and run completion.

Separate human image scope and bounded provider authorization gates
are implemented through Migrations 022 and 023.

Authenticated review interfaces, final media approval and publication
approval gates remain planned.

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

- Automated external source discovery and candidate generation.
- Automated recovery of stale manual workflow runs.
- Live AGT-07 analytics integration, automatic task dispatch and remaining production and publication approval enforcement.
- Independent external source verification and authenticated fact-check review workflows.
- Additional script revision cycles beyond V3.
- Audio-based narration timing verification.
- Revision concurrency hardening and complete retry accounting.
- Remaining visual asset generation, live footage search, authorized footage retrieval and voice generation integrations.
- Video rendering worker and production media storage.
- Authenticated human review interfaces and downstream approval workflows.
- YouTube OAuth publishing and analytics.
- Production monitoring, backup restoration testing and deployment hardening.

RES-02 and RES-03 associate research runs with their channel profile.
RES-02 stores keyword-result video evidence; RES-03 stores raw recent
video snapshots from the first search-result page. Approximate result
counts are not search volume. Derived metric generation and topic-signal
aggregation are inactive pending YouTube API policy review.

RES-04 loads registered competitors and retrieves public channel and
video data using channels.list, playlistItems.list and videos.list.
It stores per-run snapshots and verifies persistence before completion.
Competitor discovery is manual and private analytics are unavailable.

RES-05 ranks independently assessed editorial candidates using a versioned weighted rubric. Score snapshots are verified before run completion. SYS-01 handles matching failed scoring runs. Scores are not derived from YouTube API statistics and do not represent predicted audience demand.

RES-06 selects a ranked topic from completed scoring results, loads profile-linked curated evidence and produces a structured research_v1 brief. Source references and limitations are preserved. Persisted JSON and evidence counts are verified before completion. Human review remains pending.

## 12. Architecture Status

Current development stage:

Phase 5 - Media Workflow Development: MED-01 deterministic storyboard creation, MED-02 separately authorized static image draft generation and MED-04 local narration draft generation are implemented and tested for the recorded V3 Shorts draft. MED-03 is partially implemented with verified no-footage execution and synthetic positive search/cache testing. Live Pixabay search, final visual and audio approval, audio cleanup, timeline alignment, licensing verification, remaining media workflows and production authorization remain pending.

Phase 4 script workflows SCR-01 through SCR-04 are implemented and tested within the manual Shorts scope. Production hardening and additional regression testing remain pending.

Phase 3 implementation status: AGT-01 draft supervisor planning, AGT-02 manual research analysis, AGT-03 approved-research script generation, AGT-04 revision-aware supplied-evidence assessment, SCR-04 targeted script revision, APR-02 script approval, AGT-05 creative planning and AGT-06 SEO metadata preparation are implemented and tested. AGT-07 is partially implemented and synthetic-tested; live analytics remains pending. All six core research workflows remain implemented and tested. API data retention and production compliance review remain pending.

The architecture will be updated as individual components are
implemented, tested and verified.

Planned features must not be represented as completed features.

## Human-Directed Revision and Approval Boundary

V1, V2 and V3 remain separate script versions.

A recorded V2 human revision-required decision authorizes SCR-04
to create V3 using the exact V2 snapshot and linked assessments.

AGT-04 validates V3 parent-revision and human-review lineage across
database and JavaScript processing stages.

Human approval is stored separately from the AI report and draft.
The application role has SELECT-only access to human review tables.

V3 has a separate human editorial approval recorded through APR-02.

Independent verification, authenticated review interfaces, approval
supersession and automatic production authorization remain pending.

The creative planning gate does not authorize automatic dispatch,
media production or publication.

V4 and later revision cycles are not implemented.


## Approval-Gated Creative Planning

Migration 018 adds the Creative Agent persistence boundary.

    APR-02 creative approval gate
        -> Eligible creative context
        -> Immutable run context snapshot
        -> Groq structured visual proposal
        -> Deterministic approved script reconstruction
        -> Creative plan persistence
        -> Completion and review restrictions

The workflow preserves the selected script version, supervisor task,
human approvals, reviewed report references and source evidence.

One storyboard scene is constructed for each approved script segment.
Model-generated visual proposals are kept separate from canonical
narration, timing and on-screen text. Asset requirements remain
planned, not generated or licensed.

Database triggers revalidate eligibility and snapshot integrity.
Column-level UPDATE grants restrict the application role to run
execution metadata. Creative plans cannot be modified by that role.

AGT-05 extended SYS-01 failure handling to eleven application run tables. AGT-06 subsequently extends coverage to twelve.

The creative plan does not authorize media generation, automatic
dispatch or publication. Visual semantics, actual audio timing,
font and asset rights, and readability require downstream review.


## SEO Metadata Planning

Migration 019 adds a separate SEO persistence boundary.

    APR-02 approved script context
        -> Completed AGT-05 creative draft
        -> AGT-06 supervisor task eligibility
        -> Immutable SEO run context
        -> Groq structured metadata proposal
        -> Character limits and wording validation
        -> Deterministic source URL attribution
        -> SEO metadata draft persistence
        -> Completion verification and human review

The eligibility view reconciles the selected script approval,
creative dependency, source evidence and supervisor task.

The creative plan remains pending review. A completed AGT-05
execution is a dependency condition, not human creative approval.

SEO metadata is stored separately from the approved script and
creative plan. Original model proposals, normalization records
and reviewer warnings remain available for audit.

The assigned task limits titles to 100 characters, descriptions
to 150 characters including the appended source URL, and tags to
10–12 unique entries.

Metadata recommendations do not modify the approved narration
or authorize changes to canonical on-screen text.

Database triggers enforce identity, context snapshot integrity,
lineage, source attribution and completion requirements.

The application role can insert runs and drafts but cannot
modify saved metadata or approval snapshots.

The successful V3 execution and controlled failure were verified.
At the AGT-06 milestone, SYS-01 supported failure tracking across twelve application run tables.

No external SEO metrics provider is integrated. Metadata relevance
does not establish search volume, ranking or audience demand.

Human metadata and visual review remain mandatory. Media generation,
automatic dispatch and publication authorization remain false.

## Synthetic Analytics Validation

Migration 020 introduces a separate test-only analytics boundary.

    Administrator-created synthetic input snapshot
        -> Profile-linked eligible analytics context
        -> PostgreSQL deterministic metric calculation
        -> Immutable analytics run context
        -> JavaScript metric reconciliation
        -> Groq structured qualitative interpretation
        -> Finding and recommendation validation
        -> Test-only report persistence
        -> Completion and snapshot verification

The analytics context preserves input records, derived record-level
metrics and aggregate metric summaries.

Interactions are calculated as the sum of likes, comments and shares.
Average watch seconds per view uses total watch seconds divided by
total views. Interactions per 100 views is a count ratio, not a
unique-user engagement rate.

Zero-view ratios remain null instead of being replaced with zero.
Aggregate ratios are computed from aggregate totals rather than
unweighted averages of individual record ratios.

The model does not establish numeric evidence. Structured numeric
observations originate from SQL calculations and are reconciled
before report persistence.

Administrator-created fixtures are read-only to the application role.
The application role can insert runs and reports and update only
permitted run metadata. Input and report snapshots remain protected
from application-role modification.

Database triggers enforce input lineage, synthetic scope, metric
integrity, report linkage and run completion requirements.

Successful synthetic execution 301 and separate controlled failure
311 were verified. At the AGT-07 milestone, SYS-01 covered thirteen application run tables.

AGT-07 remains manually executed and inactive. Its error workflow
reference is persisted and verified, but its own failure path has
not been tested independently.

This implementation cannot establish actual channel performance
or authorize production growth experiments.

A future authorized post-publication integration must supply
verified channel and video analytics through the appropriate
analytics ingestion workflows. Synthetic fixtures must remain
separate from genuine performance data.

Production analytics, growth recommendations, automatic dispatch
and publication authorization remain false.


## SCR-01 Script Generation Architecture

SCR-01 separates script generation orchestration from the
existing AGT-03 generation implementation.

~~~mermaid
flowchart TD
    A["SCR-01 Manual Trigger"] --> B["Script Generation Config"]
    B --> C["Execute AGT-03"]
    C --> D["Receive Script Generation Request"]
    D --> E["Validate Script Generation Input"]
    M["AGT-03 Manual Trigger"] --> N["Set Scriptwriter Config"]
    E --> F["Create Scriptwriter Run"]
    N --> F
    F --> G["Load Approved Research Context"]
    G --> H["Build Structured Request"]
    H --> I["Groq Structured Response"]
    I --> J["Deterministic Script Reconstruction"]
    J --> K["Validate and Persist Draft"]
    K --> L["Verify AGT-03 Completion"]
    L --> O["Verify SCR-01 Completion"]
~~~

### Sub-workflow Contract

SCR-01 passes five configuration fields:

- channel_profile_id
- research_review_id
- provider
- model_id
- target_duration_seconds

The child validates input types and supported configuration
before creating an application run.

SCR-01 waits for the child workflow to complete and verifies
the returned execution result.

AGT-03 retains its original manual execution branch.

### Structured Generation Contract

The model returns narration_units and on_screen_units.
Each unit contains text, a factual classification and source
references.

The validator constructs final segment text and factual claims
from the same text units, preventing independent model-generated
claim wording from creating exact-text membership mismatches.

Source references, segment structure, timing and persistence
checks remain enforced.

The stored scriptwriter_v1 payload format is unchanged.

### Persistence and Failure Handling

SCR-01 reuses the existing AGT-03 application run and draft tables.

No separate orchestration run table or database migration
is introduced.

Parent and child executions remain traceable in n8n.
Application run metadata references the child execution.

SYS-01 continues to handle matching failed application runs.
The existing thirteen-table error handler is unchanged.

### Verified Integration

- Successful AGT-03 child execution: 324.
- Successful full SCR-01 parent execution: 326.
- Four verified script segments in each successful test.
- Exact claim-text membership verified.
- Original research approval and persistence guards preserved.
- Twelve AGT-03 nodes and four SCR-01 nodes verified.

### Authorization Boundary

SCR-01 produces unverified V1 script drafts only.

Structural validation, fact-checking and separate human
editorial approval remain necessary.

The new drafts do not inherit approvals from earlier scripts.

Automatic dispatch, creative planning and publication
authorization remain false.

Actual audio timing and factual classification completeness
have not been independently verified.

SCR-02 provides reusable read-only validation of stored scripts. SCR-03 implements synchronous validation and snapshot-bound fact-checking orchestration.


## SCR-02 Script Validation Architecture

SCR-02 separates independent structural validation from
script generation and factual evidence assessment.

~~~mermaid
flowchart TD
    A["Manual Trigger"] --> B["Script Validation Config"]
    B --> K["Validate Script Validation Input"]
    L["Reusable Sub-workflow Trigger"] --> K
    K --> C["Read-only PostgreSQL Context Load"]
    D[("Existing V1/V2/V3 Script Records")] --> C
    E[("Approved Research and Evidence")] --> C
    F[("Revision and Human Review Records")] --> C
    C --> G["Deterministic JavaScript Validator"]
    G --> H{"Validation Result"}
    H -->|Passed| I["Validation Result and SHA-256 Fingerprint"]
    H -->|Failed| J["Workflow Error"]
~~~

The workflow supports manual execution and synchronous sub-workflow invocation. It returns the validation result and stored-script fingerprint without independently dispatching another workflow.

### Version Selection

- The original selector explicitly selects V1.
- A matching revision UUID selects V2 or V3.
- The configured version number must match the selected revision.
- Invalid selectors and identity mismatches are rejected.
- V3 validation checks parent revision and human review linkage.

### Validation Layers

1. Completed upstream run and research approval checks.
2. Selected script identity and version integrity.
3. Immutable research and script context verification.
4. Original source-evidence reconciliation.
5. Segment role, sequence and timing validation.
6. Claim ownership, exact-text membership and source-reference validation.
7. Documented revision normalization compatibility.
8. Narration word-count and estimated pacing reconciliation.

Overall narration pace must remain within the existing
90-200 WPM development limits.

Segment pacing outside the preferred 135-155 WPM range
is recorded as an advisory warning.

### Database and Execution Boundaries

SCR-02 performs a parameterized SELECT query against existing
scriptwriter, research, revision and human review objects.

The JavaScript validator does not perform database writes.

No additional run table, validation-report table or migration
is introduced. Validation results remain in n8n execution
output subject to execution-data retention.

The existing Central Error Handler reference is configured.
Its thirteen-table application run handling is unchanged.

### Verification Evidence

- New V1 draft: four segments and eight claims verified.
- Revised V2 draft: four segments and three claims verified.
- Human-directed V3 draft: four segments and three claims verified.
- Three source records verified in each successful execution.
- Mismatched version and revision selection rejected.
- Six in-memory invalid payload variants rejected.
- Final V1 regression and repository export audit passed.

### Authorization Boundary

Structural validation is separate from factual assessment
and human editorial approval.

SCR-02 never grants fact-check approval, script approval,
creative planning authorization or publication permission.

Previously recorded human approval decisions remain unchanged.

Complete factual claim detection, independent external evidence
verification and measured narration timing remain outstanding.

Live normalization fallback, long-form generation validation
and SCR-02-specific Central Error Handler execution testing
remain unverified.

SCR-03 consumes the read-only validation output before invoking AGT-04.

## SCR-03 Snapshot-Bound Fact-Checking Architecture

~~~mermaid
flowchart TD
    A["Manual SCR-03 Execution"] --> B["Fact-checking Config"]
    B --> C["Execute SCR-02"]
    C --> D{"Structural Validation Passed?"}
    D -->|No| X["Stop Workflow"]
    D -->|Yes| E["Verify Identity and Fingerprint"]
    E --> F["Execute AGT-04"]
    F --> G{"Selected Version and Fingerprint Match?"}
    G -->|No| X
    G -->|Yes| H["Create Fact-check Run"]
    H --> I["Supplied-evidence LLM Assessment"]
    I --> J["Validate and Persist Report"]
    J --> K["Reconcile Counts and Snapshot"]
    K --> L["Pending Human Review"]
~~~

### Snapshot Integrity Contract

SCR-02 computes the fingerprint using PostgreSQL:

~~~sql
encode(
    sha256(convert_to(selected.script_payload::TEXT, 'UTF8')),
    'hex'
)
~~~

The selected script identity, revision selector, version number,
validation version and fingerprint are returned to SCR-03.

SCR-03 validates the returned context before invoking AGT-04.

The AGT-04 sub-workflow input requires a successful structural
validation flag and the supplied fingerprint. Its database
creation guard compares that fingerprint with the selected
stored script representation before inserting an application run.

The completed assessment exposes the persisted run snapshot
fingerprint. SCR-03 reconciles identity, version, fingerprint,
execution identifiers, source counts, registered and unregistered
claims, deterministic verdict counts and safety boundaries.

The direct-manual AGT-04 path remains available and is explicitly
distinguished from the validated-snapshot mode.

### Persistence and Error Handling

- SCR-02 remains read-only.
- SCR-03 has no direct database or external API node.
- AGT-04 retains ownership of fact-check run and report persistence.
- No additional migration or orchestration run table is introduced.
- Application run metadata references the AGT-04 child execution.
- Parent and validation identifiers are exposed in n8n execution output.
- All three workflows reference the existing SYS-01 error handler.
- Existing thirteen-table centralized failure handling is unchanged.
- Incorrect fingerprints are rejected before run insertion.

### Verification and Authorization

Live V1 and V2 orchestration completed successfully.
The invalid-fingerprint test created no new run or report.
Database verification confirmed preserved prior human decisions.

Snapshot matching is not independent factual verification,
cryptographic authentication of a human approval or proof of
complete claim coverage.

Human fact-check review and editorial approval remain separate.
Creative planning, automatic dispatch and publication permission
are not granted by SCR-03.

Additional testing remains necessary for V3 end-to-end
orchestration, the direct-manual AGT-04 regression, long-form
scripts and the final corrected dynamic Boolean mapping.


## MED-01 Deterministic Storyboard Architecture

MED-01 produces an immutable planning artifact from an exact
approved script version and completed AGT-05 creative plan.

The workflow consumes the APR-02 creative planning gate but
does not extend that approval to actual media generation.

The storyboard planning path is independent of the AGT-06
metadata review path.

### Data Flow

~~~mermaid
flowchart TD
    A["APR-02 Approved Script Context"] --> C["Eligible Storyboard Context"]
    B["AGT-05 Creative Plan"] --> C
    C --> D["Create Storyboard Run"]
    D --> E["Validate Exact Context Snapshot"]
    E --> F["Deterministic Manifest Validation"]
    F --> G["Persist Storyboard Draft"]
    G --> H["Verify Run Completion"]
    H --> I["Pending Human Review"]

    D -. Failure .-> X["SYS-01 Error Handler"]
    E -. Failure .-> X
    F -. Failure .-> X
    G -. Failure .-> X
    H -. Failure .-> X
~~~

### Persistence Architecture

Migration 021 introduces the following database objects:

| Object | Responsibility |
|---|---|
| media_storyboard_eligible_context | Recheck approved script and creative plan eligibility |
| media_storyboard_runs | Track execution status and immutable input context |
| media_storyboards | Persist validated storyboard drafts |
| validate_media_storyboard_run() | Enforce run identity and completion integrity |
| validate_media_storyboard() | Validate persisted storyboard payload and counts |

The eligibility view derives a deterministic manifest from
the approved script and original creative plan.

SQL rechecks current eligibility before run creation,
context loading, storyboard persistence and completion.

JavaScript reconstructs the expected storyboard and checks
source evidence, approved text, timeline continuity,
asset references, review warnings and authorization flags.

### Artifact Boundaries

A storyboard draft contains:

- Exact approved script lineage.
- Original creative scene proposals.
- Preserved factual claims and source evidence.
- Millisecond-based scene boundaries.
- Flat asset requirement manifest.
- Original creative warnings and normalization records.
- Pending review and licensing states.
- Explicitly blocked production authorization.

The artifact contains planned asset descriptions,
not generated media files.

### Permission Model

The application role may read eligible context and insert
validated storyboard runs and drafts.

Only approved run lifecycle columns may be updated.
Context snapshots and storyboard payloads are not writable
through application-role UPDATE permissions.

Run completion requires a matching persisted storyboard.

### Error Handling

SYS-01 adds matching failure updates for
`public.media_storyboard_runs`.

The Central Error Handler supports fourteen application run
tables following Migration 021.

Controlled failure execution 377 was reconciled against the
persisted error log. The failed run retained its input context,
created no storyboard and did not alter the successful drafts.

Previous error-handling SQL was preserved. Full live regression
of the previous thirteen integrations remains outstanding.

### Verified Development Scope

Executions 370 and 375 produced the recorded V3 Shorts storyboard
with four scenes, twelve asset requirements, eight review warnings
and a continuous estimated 45000-millisecond timeline.

A mismatched version selector was rejected without creating
a new storyboard run.

Actual audio duration, independent factual verification,
visual accuracy and asset licensing remain unverified.

Separate human review and media authorization are prerequisite
boundaries for future image, footage, voice and rendering workflows.

Automatic dispatch and publication remain unauthorized.

## MED-02 Authorized Image Generation Architecture

### Approval Boundaries

Migration 022 binds human image scope approval to exact storyboard,
script and asset snapshots.

Migration 023 independently binds provider selection and generation
authorization to the approved image scope.

The tested authorization permits four original static illustrations.
Creative planning approval alone cannot authorize image generation.
The image draft authorization cannot authorize rendering or publishing.

### Execution Flow

~~~mermaid
flowchart TD
    A["MED-01 Storyboard Draft"] --> B["Human Image Scope Approval"]
    B --> C["Bounded Generation Authorization"]
    C --> D["Create Authorized Generation Run"]
    D --> E["Validate Request Plan"]
    E --> F["Reserve Next Asset Request"]
    F --> G["Cloudflare Workers AI"]
    G --> H["Validate Provider Image Response"]
    H --> I["Persist Image and SHA-256"]
    I --> J["Verify Request Completion"]
    J --> K{"All Requests Completed?"}
    K -->|No| F
    K -->|Yes| L["Reconcile Image Batch"]
    L --> M["Completed Draft Generation"]
    M --> N["Pending Human Visual Review"]
    F -. Failure .-> X["SYS-01 Error Handler"]
    G -. Failure .-> X
    H -. Failure .-> X
    I -. Failure .-> X
~~~

This diagram describes the logical execution sequence.
Manual execution and human authorization remain separate operations.

### Provider Integration

- Provider: Cloudflare Workers AI.
- Model: `@cf/black-forest-labs/flux-1-schnell`.
- Authentication: n8n-managed Bearer credential.
- Endpoint account reference loaded from authorized database context.
- Exact authorized prompt and four diffusion steps.
- Sequential HTTP requests with 120-second timeout.
- Automatic retries and redirects disabled.
- No paid fallback.

The billing plan is human-attested, not independently verified.

### Database Integrity and Permissions

Generation runs preserve immutable authorization snapshots.
Unique database constraints restrict live execution and asset
request reservations to the authorized scope.

Image validation checks provider response success, Base64
representation, supported image headers and bounded dimensions.

PostgreSQL stores validated image bytes as BYTEA and calculates
byte counts and SHA-256 fingerprints.

Application permissions allow validated inserts and restricted
lifecycle updates. Human approvals, request payloads and image
bytes cannot be modified through the application workflow role.

Completion requires reconciliation of every authorized request
with a matching persisted image.

### Error Handling

At the MED-02 milestone, SYS-01 supported fifteen application run tables and additional
image-generation request failure transitions.

The stale published handler revision discovered in execution 386
was corrected. The existing error log was preserved during recovery.
Execution 388 verified the corrected active handler version.

Request-level failure updates were tested in a rolled-back
synthetic SQL integration test.

### Verified Scope

Live execution 390 completed four authorized generation requests
and persisted four unique 1024 x 1024 JPEG images.

Database snapshots, image hashes, byte counts and request linkage
were verified. External Pillow decoding passed for every image.

These checks establish technical image integrity, not visual
accuracy, output licensing or final production suitability.

### Remaining Architecture Work

- Final visual and licensing review.
- Remaining eight storyboard asset requirements.
- 9:16 composition and actual narration timing.
- Production artifact storage and retention.
- Concurrency and retry-accounting hardening.
- Stronger controls against direct-node execution and manual replay.
- Automated stale-run recovery.
- Rendering and final publication approval.

MED-02 remains inactive for controlled manual execution.
No rendering, automatic dispatch or publication authorization
is granted by successful image draft generation.

## MED-03 Conditional Footage Collection Architecture

### Scope and Authorization Boundaries

MED-03 consumes a completed immutable storyboard from MED-01.
It does not modify approved script or storyboard snapshots.

Only assets classified as `stock_footage_candidate` enter
the positive search eligibility path.

An exact human authorization binds the asset, storyboard
context, canonical query and search policy.

Creative planning approval and image generation authorization
do not authorize external footage searches or downloads.

### Execution Flow

~~~mermaid
flowchart TD
    A["Immutable Storyboard"] --> B["Validate Collection Context"]
    B --> C{"Stock Footage Required?"}
    C -->|No| N["Not Required"]
    C -->|Yes with approved scope| D["Reserve Search Request"]
    C -->|Missing authorization| F["Reject Request"]
    D --> E{"Fresh Matching Cache?"}
    E -->|Yes| H["Load Cached Response"]
    E -->|No| G["Bounded Pixabay Search"]
    G --> I["Validate Provider Response"]
    I --> J["Persist Response Cache"]
    J --> K["Complete Search Request"]
    H --> K
    N --> L["Complete Collection Run"]
    K --> L
    L --> M["Reconcile Snapshots and Counts"]
    M --> O["Completed Metadata Collection"]
    F -. Failure .-> X["SYS-01 Error Handler"]
    D -. Failure .-> X
    G -. Sanitized failure .-> X
    I -. Failure .-> X
    K -. Failure .-> X
~~~

The workflow is manually initiated. The diagram does not
imply automatic dispatch or media production authorization.

### Provider and Cache Policy

- Configured provider: Pixabay Free API.
- Authentication: n8n-managed Query Auth credential.
- Fixed HTTPS video search endpoint.
- Search policy: `pixabay_video_search_v1`.
- Canonical human-approved query and maximum five results.
- English, film, safe search and popular ordering.
- HTTP timeout: 30 seconds.
- Automatic retries, redirects and paid fallback prohibited.
- One external request reservation per authorization.
- Fresh response cache reuse within the configured 24-hour period.
- Conservative cooldown for recent external request reservations,
  including failed reservations.

Provider request reservations do not independently establish
provider-side quota consumption or billing behavior.

### Data Model

Migration `024_create_media_footage_collection.sql` introduces:

- Human-only immutable search authorization records.
- Collection runs bound to the exact storyboard context.
- Search request records with `external_api` or `cache_hit` mode.
- Immutable validated response-cache payloads.
- Eligible, approved, fresh-cache and candidate metadata views.

Source identifiers, creator references, source-page URLs,
duration and validated video rendition metadata are preserved
without downloading media files.

Cache responses are validated against the reserved search
query, provider, policy and request identity.

Completed candidate metadata is derived from verified
request and cache relationships.

### Permission and Lifecycle Enforcement

The `youtube_app` role can read eligibility and authorization
context, create valid runs, reserve requests and persist
validated cache responses.

It cannot create human authorizations, change immutable
context snapshots, modify request payloads, edit cached
responses or delete stored records.

Database constraints and triggers enforce bounded reservations,
cache reuse, permitted lifecycle transitions and completion
requirements.

A recent external reservation prevents automatic repeated
search attempts. A fresh cache blocks a new external
reservation for the same query and policy.

### Error Handling

At the MED-03 milestone, SYS-01 integrated sixteen application run tables and two
request tables.

Collection and footage-search request failures are associated
with the originating n8n execution identifier.

Controlled execution 392 verified the actual active error
handler and failed collection run persistence.

A separate rollback-only SQL test verified a running footage
search request and its parent collection run being marked
failed by SYS-01 while unrelated runs remained unchanged.

### Verified Development Scope

Execution 394 completed the V3 no-footage path with four
scenes, twelve asset requirements and eight review warnings.

No search authorization, search request, response cache,
candidate metadata record or downloaded footage was produced.

Rollback-only synthetic integration tests verified an
authorized external-response path and a cache-hit path.
Two completed requests referenced one shared cache response.

Additional tests rejected modified request payloads,
fresh-cache bypass attempts, premature completion,
terminal transitions, malformed cache responses and
unauthorized cache modification.

All synthetic database fixtures were rolled back.

### Remaining Work and Limitations

- Live Pixabay credential and response compatibility testing.
- Live authorized provider search and end-to-end positive n8n execution.
- Human footage selection and asset licensing review.
- Separate authorization for actual footage download.
- Video file decoding and production integrity checks.
- Production cache-expiry and concurrency testing.
- Stronger direct-node execution and replay controls.
- Sensitive raw HTTP error history protection and retention policies.

Successful metadata validation does not establish visual
suitability, licensing rights or publication eligibility.

No footage download, paid usage, rendering, automatic dispatch
or publication is authorized by MED-03.

## MED-04 Local Voice Generation Architecture

### Authorization and Scope

MED-04 consumes the exact approved narration segments preserved
by a completed MED-01 storyboard. A separate human authorization
binds the storyboard snapshot, provider, model and voice
fingerprints, language, speed and maximum request count.

The current authorization permits four sequential local
narration generation requests, one per approved segment.

Narration generation is not storyboard approval, human audio
quality approval or authorization for rendering and publication.

### Worker Deployment

The optional `compose.tts.yaml` profile adds a private
`tts-worker` service without changing the base n8n and PostgreSQL
service definitions.

~~~mermaid
flowchart TD
    V["MED-04 validation"] --> R["Reserve narration request"]
    R -->|Authenticated request ID and execution ID| W["Local Kokoro TTS worker"]
    W --> C["One-time database claim"]
    C --> D[("Authorized narration snapshot")]
    D --> T["CPU ONNX inference"]
    T --> Q["PCM WAV validation"]
    Q --> N["n8n response validation"]
    N --> A[("Immutable audio bytes and metadata")]
    A --> B["Request and batch reconciliation"]
    B --> H["Pending human audio review"]
~~~

The worker implementation resides in `media_worker/tts/`.

- Python 3.12 and Kokoro ONNX 0.6.1.
- Kokoro 82M v1.0 INT8 model using CPUExecutionProvider.
- `af_heart` voice, `en-us` language and speed 1.0.
- Mono PCM16 WAV output at 24000 Hz.
- Two CPU cores and a 2 GiB container memory limit.
- One inference at a time, with sequential n8n request processing.
- Internal HTTP service on port 8000 without a host-published port.
- Bearer authentication and one-time database claims.
- No external narration API or paid inference fallback.

The model and voice artifacts are mounted read-only from a local
cache and verified against fixed SHA-256 fingerprints.

The container runs as a non-root user with a read-only root
filesystem, dropped capabilities and no-new-privileges.
Its bounded executable temporary filesystem supports the
phonemizer shared-library copy required by the runtime.

### Database and Request Lifecycle

Migration `025_create_media_voice_generation.sql` provides four
tables, three views, six functions and four validation triggers.

The authorization, run and request layers bind generation to
the exact approved narration context. Requests carry narration
fingerprints and immutable authorized model settings.

The `youtube_app` role can reserve requests and persist verified
audio, but cannot create human approval records or perform worker
claims.

The dedicated `youtube_tts_worker` role has no direct application
table access. It can execute a restricted claim function that
validates the request identity, execution context and one-time
claim eligibility.

The claim commits before inference. A failed inference does not
restore the consumed claim or silently authorize another request.

Audio bytes are stored as bounded PostgreSQL BYTEA records.
The database independently checks audio SHA-256, PCM WAV metadata,
request linkage and permitted lifecycle transitions.

### Failure Handling

SYS-01 supports seventeen application run tables and three
request tables, for twenty update targets.

Voice-generation error handling updates the parent run before
dependent requests, following the worker claim lock order.
This reduces a potential lock-order conflict but is not a
complete concurrency proof.

An actual controlled n8n failure verified run failure tracking.
A rollback-only integration verified failure of a claimed
narration request and its parent run.

### Verified Live Execution

Execution 399 completed four authorized local narration requests.
All four generated WAV drafts were stored and their hashes,
byte counts, audio metadata and request identities reconciled.

Independent WAV and SoundFile decoding verified all four
extracted files against stored fingerprints.

The storyboard estimate was 45000 ms. The combined measured
narration duration was 47319 ms, with scene-level timing
differences recorded separately. Total persisted audio bytes
were 2271472, and cumulative worker inference time was 128943 ms.

### Current Boundaries and Remaining Work

All generated audio remains draft material pending human review.
The reviewer reported a slight microphone-like ping sound;
the cause remains unconfirmed. No original audio was modified.

Audio cleanup if required, naturalness and pronunciation review,
licensing verification, subtitle synchronization and scene
timeline alignment remain pending.

Database reservation and claim guards do not make arbitrary
trusted-editor modifications safe. Full concurrency, interruption
recovery and broader regression testing remain necessary.

The service uses internal HTTP on a trusted development network.
It has no public host port but does not establish independently
enforced network egress isolation. Raw execution-history
metadata and Base64 audio require retention and access controls.

No paid usage, automatic retries, voice cloning, rendering,
automatic dispatch or publication is authorized by MED-04.
