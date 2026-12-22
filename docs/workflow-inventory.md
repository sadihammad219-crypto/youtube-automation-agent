# Workflow Inventory

**Project:** YouTube Automation Agent
**Current Stage:** Phase 5 - Media Workflow Development
**Last Updated:** 2026-12-23

## 1. Purpose

This document maintains the inventory of n8n workflows used by
the YouTube Automation Agent.

It records workflow identifiers, responsibilities, dependencies,
implementation status and testing expectations.

## 2. Workflow Naming Convention

Use the following naming convention:

CATEGORY-NUMBER | Descriptive Workflow Name

Examples:

- SYS-00 | Platform Smoke Test
- RES-01 | Channel Configuration
- SCR-01 | Script Generation
- YT-01 | YouTube Publishing

Workflow identifiers must remain stable after implementation.

## 3. Workflow Status Definitions

| Status | Meaning |
|---|---|
| Implemented | Workflow created and configured |
| Tested | Workflow successfully executed and verified |
| Planned | Workflow design is identified but implementation has not started |
| In Progress | Workflow implementation has started |
| Partially Implemented — Synthetic-Tested | Test-only implementation verified; live integration remains pending |
| Partially Implemented — Live Search Pending | No-footage execution and synthetic search/cache tests passed; live provider search and footage retrieval remain pending |
| Blocked | Workflow cannot proceed because of an unresolved dependency |

A workflow must not be marked Tested without execution evidence.

## 4. System Workflows

| ID | Workflow Name | Responsibility | Status |
|---|---|---|---|
| SYS-00 | Platform Smoke Test | Verify manual execution and structured output | Tested |
| SYS-01 | Central Error Handler | Process workflow errors and record failure details | Implemented and Tested |
| SYS-02 | Execution Monitoring | Monitor execution status and operational health | Planned |
| SYS-03 | Job State Management | Track content production job status | Planned |

## 5. Research Workflows

| ID | Workflow Name | Responsibility | Status |
|---|---|---|---|
| RES-01 | Channel Configuration | Collect channel configuration and save profiles in PostgreSQL | Implemented and Tested |
| RES-02 | Keyword Research | Collect YouTube keyword results and persist normalized video evidence | Implemented and Tested |
| RES-03 | Trend Discovery | Discover recent videos and preserve raw public evidence | Implemented and Tested |
| RES-04 | Competitor Analysis | Analyze relevant public competitor content | Implemented and Tested |
| RES-05 | Topic Scoring | Rank independently assessed editorial topics | Implemented and Tested |
| RES-06 | Research Brief | Prepare structured research findings with source references | Implemented and Tested |

## 6. AI Agent Workflows

| ID | Workflow Name | Responsibility | Status |
|---|---|---|---|
| AGT-01 | Supervisor Agent | Generate and validate draft specialist-agent task plans | Implemented and Tested |
| AGT-02 | Research Agent | Analyze curated evidence, research gaps and editorial recommendations | Implemented and Tested |
| AGT-03 | Scriptwriter Agent | Generate structured drafts through manual or sub-workflow execution using deterministic claim construction | Implemented and Tested |
| AGT-04 | Fact-checking Agent | Assess original and revised scripts through manual or snapshot-bound sub-workflow execution | Implemented and Tested |
| AGT-05 | Creative Agent | Generate approval-gated visual concepts, storyboards and asset requirements | Implemented and Tested |
| AGT-06 | SEO Agent | Prepare approval-context-validated SEO metadata and optimization recommendations | Implemented and Tested |
| AGT-07 | Analytics Agent | Validate synthetic analytics metrics and prepare test-only interpretations | Partially Implemented — Synthetic-Tested |

## 7. Script Workflows

| ID | Workflow Name | Responsibility | Status |
|---|---|---|---|
| SCR-01 | Script Generation | Orchestrate approved-research script generation through AGT-03 | Implemented and Tested |
| SCR-02 | Script Validation | Validate stored scripts and return a SHA-256 snapshot fingerprint through manual or sub-workflow execution | Implemented and Tested |
| SCR-03 | Fact-checking | Orchestrate fresh script validation and snapshot-bound evidence assessment | Implemented and Tested |
| SCR-04 | Script Revision | Revise draft scripts using linked fact-check findings and human review directives | Implemented and Tested |

## 8. Media Workflows

| ID | Workflow Name | Responsibility | Status |
|---|---|---|---|
| MED-01 | Storyboard Creation | Construct deterministic storyboard drafts from approved scripts and validated creative plans | Implemented and Tested |
| MED-02 | Image Generation | Generate explicitly authorized original static image drafts | Implemented and Tested |
| MED-03 | Footage Collection | Conditionally collect authorized stock footage candidate metadata with response caching and review restrictions | Partially Implemented — Live Search Pending |
| MED-04 | Voice Generation | Generate explicitly authorized narration audio drafts using a local Kokoro TTS worker | Implemented and Tested |
| MED-05 | Subtitle Preparation | Prepare synchronized subtitles | Planned |
| MED-06 | Video Rendering | Submit jobs to the rendering worker | Planned |
| MED-07 | Render Monitoring | Track rendering progress and output | Planned |
| MED-08 | Asset Management | Track media references and licensing metadata | Planned |

## 9. Approval Workflows

| ID | Workflow Name | Responsibility | Status |
|---|---|---|---|
| APR-01 | Topic Approval | Obtain human approval for selected topics | Planned |
| APR-02 | Script Approval | Verify human editorial approval and creative planning eligibility | Implemented and Tested |
| APR-03 | Final Video Approval | Review the final rendered video | Planned |
| APR-04 | Publishing Approval | Record explicit publication authorization | Planned |

## 10. Publishing Workflows

| ID | Workflow Name | Responsibility | Status |
|---|---|---|---|
| YT-01 | YouTube Authentication | Manage authorized YouTube connection | Planned |
| YT-02 | Metadata Preparation | Prepare title, description and tags | Planned |
| YT-03 | Thumbnail Publishing | Upload the approved thumbnail | Planned |
| YT-04 | Video Upload | Upload the approved video | Planned |
| YT-05 | Publishing Scheduler | Manage scheduled publication | Planned |
| YT-06 | Publishing Verification | Verify upload and publication status | Planned |

## 11. Analytics Workflows

| ID | Workflow Name | Responsibility | Status |
|---|---|---|---|
| ANA-01 | Channel Analytics | Collect channel-level metrics | Planned |
| ANA-02 | Video Analytics | Collect video performance metrics | Planned |
| ANA-03 | Performance Analysis | Evaluate views, watch time and engagement | Planned |
| ANA-04 | Growth Recommendations | Generate evidence-based content recommendations | Planned |

## 12. Workflow Data Standards

Major workflows should exchange structured data containing:

- Job identifier.
- Channel identifier where applicable.
- Workflow identifier.
- Input and output data.
- Processing status.
- Creation and update timestamps.
- Source references where applicable.
- Error information when an operation fails.

Avoid relying on unstructured text when a validated data structure
can be used.

## 13. Error Handling Standards

Each production workflow should consider:

- Input validation.
- API authentication failures.
- Rate limits.
- Network timeouts.
- Retry policies.
- Duplicate job prevention.
- External service failures.
- Execution logging.
- Recovery and manual intervention.

Retries must not accidentally create duplicate YouTube uploads.

## 14. Workflow Testing Standards

Before marking a workflow as tested:

1. Validate the workflow configuration.
2. Test the successful execution path.
3. Test relevant failure scenarios.
4. Validate its output structure.
5. Verify external side effects where applicable.
6. Record execution evidence.

Critical publishing workflows require additional approval and
duplicate-prevention tests.

## 15. Workflow Export and Version Control

Important tested workflows must be exported from n8n into the
corresponding repository directory.

Exported workflow files must be reviewed for:
- Credentials and secrets.
- Personal information.
- Environment-specific values.
- Unnecessary execution data.

Workflow JSON files should be committed only after review.

## 16. Current Implementation Status

Selected workflow implementation details:

### SYS-00 | Platform Smoke Test

**Status:** Tested
**Export:** `workflows/shared/SYS-00-platform-smoke-test.json`

Verified:
- Manual Trigger and Edit Fields nodes.
- Four expected output fields.
- Successful workflow execution.
- Workflow and execution persistence in PostgreSQL.

### RES-01 | Channel Configuration

**Status:** Implemented and Tested
**Export:** `workflows/research/RES-01-channel-configuration.json`

Verified:
- Form submission and server-side validation.
- Parameterized PostgreSQL profile insertion.
- UUID and timestamp defaults.
- Duplicate YouTube Channel ID detection.
- Separate success, duplicate and general database error responses.
- Valid and invalid input tests.
- Five temporary test profiles removed.

The latest local n8n export contained twenty-seven workflows. Twenty-four repository workflows are exported: SYS-00, SYS-01 Central Error Handler, RES-01 through RES-06, AGT-01 through AGT-07, SCR-01 through SCR-04, APR-02, and MED-01 through MED-04. MED-04 has verified live local narration draft generation; audio quality, licensing and timeline alignment remain pending. AGT-07 remains synthetic-tested only. MED-03 has a verified no-footage execution and synthetic search/cache integration evidence; live provider search remains pending. Three temporary test workflows are unpublished and excluded: controlled-error, Groq structured-output and Cloudflare model metadata tests.

## 17. Future Maintenance

Update this inventory whenever a workflow is created, modified,
tested, deprecated or removed.

Keep workflow status aligned with actual implementation evidence.

Current stage: Phase 5 - Media Workflow Development.


## RES-01 | Channel Configuration

**Status:** Implemented and tested
**Workflow export:** `workflows/research/RES-01-channel-configuration.json`

### Purpose
Collect YouTube channel configuration and store profiles in PostgreSQL.

### Nodes
1. On form submission
2. Validate Channel Profile
3. Execute a SQL query
4. Inspect Database Error
5. Classify Database Error
6. Response - Duplicate Channel
7. Response - Database Error
8. Response - Profile Created

### Flow
- Form submission → validation → PostgreSQL INSERT.
- PostgreSQL success → Profile Created response.
- PostgreSQL error → error inspection → duplicate classification.
- Duplicate errors → Duplicate Channel response.
- Other database errors → Database Error response.

### Input Fields
- Profile Name (required)
- YouTube Channel ID (optional)
- Niche (required)
- Sub Niches (optional)
- Target Audience (required)
- Content Language (required)
- Target Region (required, two-letter uppercase country code)
- Content Formats (required: long_form, shorts, live; 1–3 selections)
- Brand Voice (optional)
- Goals (optional)
- Excluded Topics (optional)
- Posting Frequency (required, integer 1–50)

### Database
- Database: `youtube_agent_app`
- Table: `public.channel_profiles`
- Insert method: Parameterized PostgreSQL query
- Array columns: `sub_niches`, `content_formats`, `content_goals`, `excluded_topics`
- Duplicate protection: UNIQUE constraint on `youtube_channel_id`
- Generated fields: UUID, status, timestamps

### Error Handling
- Success: Profile Created completion response.
- Duplicate channel ID: Duplicate Channel completion response.
- Other database errors: Generic database error completion response.
- Invalid form values: Rejected by the validation Code node.

### Verified Tests
- Successful profile insertion
- Invalid country code rejection
- Duplicate YouTube Channel ID rejection
- General database error handling
- Five temporary test profiles deleted after testing

### Operational Notes
- PostgreSQL errors are routed through the error output.
- Internal database error details are not exposed in user-facing messages.
- The production INSERT query was restored after controlled error testing.


## RES-02 | Keyword Research

**Status:** Implemented and tested
**Export:** `workflows/research/RES-02-keyword-research.json`

### Nodes
1. When clicking ‘Execute workflow’
2. Set Research Config
3. Create Research Run
4. Search YouTube Videos
5. Fetch Video Details
6. Normalize Video Evidence
7. Prepare Video Evidence Batch
8. Save Video Evidence
9. Update Research Run Metadata

### Flow
- Configure channel profile UUID, query, region, language, order and maximum result count.
- Create a PostgreSQL research run and capture the n8n execution ID.
- Search YouTube videos and retrieve video details.
- Normalize video metadata, duration and statistics.
- Prepare one evidence batch and save it against the research run.
- Store the API's approximate result count and mark the run completed.

### Database
- `public.keyword_research_runs`
- `public.keyword_video_evidence`
- Research-run/video uniqueness is enforced by a unique constraint.
- Duplicate evidence within the same run is ignored on conflict.
- Run lifecycle: `running`, `completed`, `failed`.

### Verified Tests
- YouTube Data API v3 search and video-details requests succeeded.
- Nine normalized video records were inserted in one research run.
- PostgreSQL verification confirmed nine stored and nine unique video IDs.
- Research result estimate, execution ID and completion timestamp were stored.
- The workflow completed successfully end-to-end.

**Profile integration test:** Execution 98 completed for UnKnown Fact with 25 stored videos. The exported workflow requires replacing the profile UUID placeholder.

**Data limitation:** `total_results_estimate` stores YouTube's approximate search-result count. It is not a monthly keyword search-volume metric.

## SYS-01 | Central Error Handler

**Status:** Implemented and tested
**Export:** `workflows/shared/SYS-01-central-error-handler.json`

### Nodes
1. Error Trigger
2. Normalize Workflow Error
3. Persist Workflow Error

### Flow
- Receive automatic workflow execution errors.
- Normalize execution, workflow, node and error details.
- Insert a shared error record in PostgreSQL.
- Match the n8n execution ID to a running research or agent run.
- Mark the matching research or agent run as failed.

### Database
- `public.workflow_error_logs`
- Updates matching running records in `public.keyword_research_runs`, `public.trend_discovery_runs`, `public.competitor_analysis_runs`, `public.topic_scoring_runs`, `public.research_brief_runs`, `public.supervisor_agent_runs`, `public.research_agent_runs`, `public.scriptwriter_agent_runs`, `public.fact_check_agent_runs` and `public.script_revision_runs`.
- Duplicate error logs for the same non-null execution ID are prevented.

### Verified Failure-Handling Tests
- A temporary webhook workflow triggered `Force Controlled Failure`.
- SYS-01 successfully inserted the corresponding workflow error log.
- SYS-01 updated the matching running research record to `failed`.
- The test workflow's PostgreSQL result and database records were verified.
- The temporary `SYS-01 | Controlled Error Test` workflow was unpublished
  after testing and is excluded from production workflow exports.

**RES-03 failure-path evidence:**
- n8n execution ID: `78`
- Trend run ID: `dcf622a4-cf83-4791-9707-7b4051513667`
- Final status: `failed`
- Failed stage: `Force Controlled Failure`
- Error log ID: `1ede5756-7ae3-468c-b09b-39174607f172`
- PostgreSQL verification confirmed that the error log and failed trend
  run shared execution ID `78`.


## RES-03 | Trend Discovery

**Status:** Implemented and tested
**Export:** `workflows/research/RES-03-trend-discovery.json`

### Purpose
Discover recent YouTube videos for a configured query and region, preserve
raw video snapshots against the configured channel profile.

### Nodes
1. When clicking ‘Execute workflow’
2. Set Trend Config
3. Create Trend Discovery Run
4. Search Recent Videos
5. Fetch Trend Video Details
6. Normalize Trend Video Data
7. Save Trend Video Snapshots
8. Update Trend Discovery Run Metadata

### Database
- `public.trend_discovery_runs`
- `public.trend_video_snapshots`
- `public.trend_topic_signals` (legacy schema; inactive in the current workflow)
- Migration: `006_create_trend_discovery.sql`
- Video uniqueness per run and topic uniqueness per run/source type
  are enforced by database constraints.

### Processing
- Search recent videos using YouTube Data API v3 `search.list`.
- Retrieve video details using `videos.list`.
- Normalize duration, statistics, tags, language and thumbnail metadata.
- Associate each new run with its channel profile UUID.
- Preserve raw public statistics without calculating derived metrics.
- Persist video snapshots, then mark the run completed.
- Topic-signal aggregation nodes have been removed pending API policy review.
- SYS-01 is configured to mark a matching running trend run as failed
  when its n8n execution fails.

### Historical Successful Execution (Previous Version)
- Trend run ID: `a9f04424-ea69-4f51-beb7-8df2989fb1bb`
- Status: `completed`
- YouTube API approximate result count: `100241`
- Video snapshots inserted: `25`
- Historical topic signals inserted: `378` (legacy implementation).

### Current Profile Integration Test
- Execution ID: `99`
- Profile: UnKnown Fact
- Query: artificial intelligence innovations
- Status: completed
- Saved video snapshots: 25
- Non-null derived view metrics: 0
- Non-null derived engagement metrics: 0
- Current exported workflow: 8 nodes.
- Replace the profile UUID placeholder after import.

### Data Limitations
- `total_results_estimate` is YouTube's approximate search-result count,
  not search volume.
- The workflow currently processes the first search results page only.
- `relevanceLanguage` is a relevance hint, not a strict language filter.
  Results can contain videos in other languages and different formats.
- Raw snapshots do not establish recent growth or topic demand.
- Derived metric generation and topic-signal aggregation are inactive.
- Historical derived-data cleanup and automated retention enforcement remain pending.

### Verified Failure-Path Test
A controlled failure was triggered through the temporary SYS-01 test
workflow. SYS-01 successfully logged the error and marked the matching
RES-03 trend run as failed. The execution ID, trend run ID and error log
were verified together in PostgreSQL.

## RES-04 | Competitor Analysis

**Status:** Implemented and tested

**Export:** `workflows/research/RES-04-competitor-analysis.json`

### Nodes
1. When clicking Execute workflow
2. Set Competitor Config
3. Create Competitor Analysis Run
4. Load Competitor Channels
5. Fetch Competitor Channel Details
6. Normalize Competitor Channel Data
7. Save Competitor Channel Snapshots
8. Fetch Competitor Recent Uploads
9. Prepare Competitor Video Batches
10. Fetch Competitor Video Details
11. Normalize Competitor Video Data
12. Save Competitor Video Snapshots
13. Update Competitor Analysis Run Metadata
14. Verify Competitor Run Completion

### Database
- `public.competitor_channels`
- `public.competitor_analysis_runs`
- `public.competitor_channel_snapshots`
- `public.competitor_video_snapshots`
- Migration: `007_create_competitor_analysis.sql`

### Implementation
- Loads enabled competitors for a selected channel profile.
- Uses YouTube channels.list, playlistItems.list and videos.list.
- Defaults to five channels and ten recent uploads per channel.
- Deduplicates video IDs and batches requests by fifty IDs.
- Persists normalized public channel and video statistics.
- Uses parameterized SQL and per-run upserts.
- Verifies persisted snapshot counts before completing the run.
- Integrates with SYS-01 automatic failure tracking.
- Requires replacing the profile UUID placeholder after import.
- Missing statistics are stored as null.

### Verified Successful Executions
- Execution 82: completed with 5 channel and 50 video snapshots.
- Execution 93: completed with 5 channel and 50 video snapshots.
- PostgreSQL confirmed 10 videos for each registered competitor.
- Initial profile: UnKnown Fact.

### Verified Controlled Failure
- Execution ID: 96
- Failed run ID: `963e0082-a0ac-4b00-8024-d563053e1a82`
- Error log ID: `7a424a3f-189e-4c7c-b213-9404c3c88de8`
- Failed stage: Force Controlled Failure
- Status: failed
- Matching execution IDs verified in PostgreSQL.
- Temporary test workflow unpublished after verification.

### Limitations
- Competitor selection is manually curated.
- The workflow retrieves a limited sample of recent uploads.
- Only public API statistics are available, not private competitor analytics.
- Automated API data refresh and retention enforcement remain planned.

## RES-05 | Topic Scoring

**Status:** Implemented and tested

**Export:** `workflows/research/RES-05-topic-scoring.json`

### Nodes (Execution Order)

1. When clicking Execute workflow
2. Set Scoring Config
3. Create Topic Scoring Run
4. Load Topic Candidates
5. Calculate and Rank Topic Scores
6. Save Ranked Topic Scores
7. Update Topic Scoring Run Metadata
8. Verify Topic Scoring Run Completion

### Database

- `public.topic_candidates`
- `public.topic_scoring_runs`
- `public.topic_scores`
- Migration: `008_create_topic_scoring.sql`

### Editorial Scoring Rubric

Rubric version: `editorial_v1`

| Criterion | Weight |
|---|---:|
| Niche relevance | 25% |
| Audience suitability | 25% |
| Originality | 20% |
| Educational value | 20% |
| Production feasibility | 10% |

Each criterion is independently assessed on a scale of 1–5.
The weighted total score ranges from 0 to 100.

### Implementation

- Loads enabled editorial candidates for the selected channel profile.
- Filters candidates by supported content formats.
- Validates scoring criteria and weights.
- Calculates weighted scores and deterministic ranking.
- Persists per-run score snapshots using parameterized SQL.
- Verifies expected, saved and matching score records before completion.
- Integrates with SYS-01 automatic failure handling.
- Uses a portable channel profile UUID placeholder.

### Verified Successful Execution

- Execution ID: 100
- Scoring run ID: `15312f9b-63a6-4edf-a3f0-c0f2badd63f1`
- Expected candidates: 10
- Saved scores: 10
- Verified scores: 10
- Final status: completed
- Top topic: Why AI Can Sound Confident and Still Be Wrong
- Editorial score: 96/100
- Content format: shorts

### Verified Controlled Failure

- Execution ID: 109
- Failed run ID: `b6ba4de5-1ce1-480d-aca4-1c0577db18d8`
- Error log ID: `073a1dd8-2a58-4b91-8286-b405c38e3a41`
- Failed stage: Force Controlled Failure
- Final status: failed
- Matching execution IDs verified in PostgreSQL.
- Temporary controlled test workflow unpublished.

### Limitations

- Editorial inputs are manually curated and subjective.
- Scores are not derived from YouTube API statistics.
- Scores do not predict views, revenue or audience demand.
- Automated candidate generation remains planned. RES-06 creates structured briefs using curated sources.

## RES-06 | Research Brief

**Status:** Implemented and tested

**Export:** `workflows/research/RES-06-research-brief.json`

### Nodes (Execution Order)

1. When clicking Execute workflow
2. Set Brief Config
3. Create Research Brief Run
4. Load Research Brief Context
5. Build Research Brief
6. Save Research Brief
7. Update Research Brief Run Metadata
8. Verify Research Brief Run Completion

### Database

- `public.topic_research_sources`
- `public.research_brief_runs`
- `public.research_briefs`
- Migration: `009_create_research_briefs.sql`

### Implementation

- Selects a ranked topic from the latest completed scoring run.
- Loads channel profile, topic and independent editorial assessment.
- Retrieves curated source evidence and prioritizes distinct source URLs.
- Requires at least two evidence records and two distinct source URLs.
- Builds a structured, versioned `research_v1` JSON brief.
- Preserves source references, supported claims and limitations.
- Produces format-specific suggested outlines without generating new factual claims.
- Prevents duplicate brief insertion per run.
- Verifies the entire persisted JSON payload and evidence counts.
- Integrates with SYS-01 automatic failure handling.
- Retains pending human review status.

### Verified Successful Execution

- Execution ID: 111
- Research brief run ID: `81b4b1b2-7f51-401d-b394-5ca14ff851ab`
- Research brief ID: `e1d6197c-038a-40e4-85ab-5468d872aa17`
- Expected, saved and verified evidence: 3
- Distinct source URLs: 3
- Final status: completed
- Review status: pending_review

### Verified Full Workflow Re-execution

- Run ID: `b412f3ac-f02a-4e88-869f-7bc543ba8b81`
- Research brief ID: `3c9719f3-ac48-4a2c-a4f7-43e986513183`
- Expected, saved and verified evidence: 3
- Final status: completed
- Review status: pending_review
- Topic: Why AI Can Sound Confident and Still Be Wrong

### Verified Controlled Failure

- Execution ID: 120
- Failed run ID: `6d1f976e-7914-40b2-adad-386e71b2617f`
- Error log ID: `07e37d14-7626-4596-9202-959681c6865d`
- Failed stage: Force Controlled Failure
- Final status: failed
- Matching execution IDs verified in PostgreSQL.
- Temporary controlled test unpublished.

### Limitations

- Research sources are curated outside the workflow.
- Source URL diversity is validated; source independence and factual accuracy
  are not automatically verified.
- Suggested outlines are rule-based, not AI-generated scripts.
- External research automation and independent source verification remain planned. AGT-04 provides supplied-evidence assessment. A separate human research-report approval gate is implemented for AGT-03.
- Research brief completion does not authorize publishing.

## Phase 2 Implementation Status

All six research workflows (RES-01 through RES-06) are implemented
and tested. The core research workflow implementation is complete.
Automated YouTube API data retention, historical derived-data cleanup
and production compliance review remain pending.

## AGT-01 | Supervisor Agent

**Status:** Implemented and tested

**Export:** `workflows/agents/AGT-01-supervisor-agent.json`

**Workflow ID:** `UiYR8fMDTwgEwYRn`

### Nodes (Execution Order)

1. When clicking Execute workflow
2. Set Supervisor Config
3. Create Supervisor Agent Run
4. Load Supervisor Context
5. Build Supervisor Request
6. Request Supervisor Plan
7. Validate Supervisor Plan
8. Save Supervisor Plan
9. Update Supervisor Agent Run Metadata
10. Verify Supervisor Agent Run Completion

### Database

- `public.supervisor_agent_runs`
- `public.supervisor_agent_plans`
- Migration: `010_create_supervisor_agent.sql`

### AI Provider Configuration

- Provider: Groq
- Primary model: `openai/gpt-oss-120b`
- Alternative model: `openai/gpt-oss-20b`
- Authentication: n8n Bearer Auth credential.
- API endpoint: OpenAI-compatible chat completions.
- Prompt and plan version: `supervisor_v1`
- Strict JSON Schema structured output.
- Free-tier development target; no automatic paid fallback.
- Provider smoke test returned valid structured JSON using 202 tokens.

### Implementation

- Selects the latest completed research brief for the channel profile.
- Loads independently curated research evidence and limitations.
- Uses source references S1, S2 and onward for structured planning.
- Sends curated research context rather than raw YouTube API data.
- Generates objectives, deliverables and risk notes for five agents.
- Validates response structure, model, source references and token usage.
- Adds deterministic task ordering, dependencies and approval requirements.
- Persists one validated draft plan per supervisor run.
- Verifies the saved payload and task count before completing the run.
- Records provider response ID and token metadata.
- Integrates with SYS-01 automatic failure handling.

### Specialist-Agent Task Sequence

| Sequence | Agent | Responsibility |
|---|---|---|
| 1 | AGT-02 | Research refinement |
| 2 | AGT-03 | Scriptwriting |
| 3 | AGT-04 | Fact-checking |
| 4 | AGT-05 | Creative planning |
| 5 | AGT-06 | SEO preparation |

The plan declares research approval requirements before scriptwriting
and fact-check approval requirements before creative and SEO work.
AGT-03 enforces the research approval gate. AGT-05 enforces separate human fact-check and editorial approval. Automatic specialist-agent dispatch remains planned.

### Verified Successful Execution

- Execution ID: 139
- Supervisor run ID: `d4825b6d-6d4b-4ee8-a15e-53fdcf45f504`
- Supervisor plan ID: `3ec9670e-3d90-440e-8ec7-3c145a9fa1e0`
- Expected, saved and verified tasks: 5
- Research sources: 3
- Prompt tokens: 899
- Completion tokens: 869
- Total tokens: 1768
- Final status: completed
- Verification status: passed
- Dispatch status: not_dispatched

### Verified Full Workflow Re-execution

- Supervisor run ID: `ecf57c08-343f-4820-8536-088b4f3b868f`
- Supervisor plan ID: `fcc3117e-0e97-4c78-8305-8c4a855b6536`
- Expected, saved and verified tasks: 5
- Prompt tokens: 899
- Completion tokens: 796
- Total tokens: 1695
- Final status: completed
- Verification status: passed
- Research review status: pending_review
- Dispatch status: not_dispatched

### Verified Controlled Failure

- Execution ID: 148
- Failed run ID: `b092e1c3-89f5-49e9-a17e-7c9a83b701a8`
- Error log ID: `81098f29-8a0c-41b6-8276-8659fa37e284`
- Failed stage: Force Controlled Failure
- Final status: failed
- Matching execution IDs verified in PostgreSQL.
- Successful execution 139 remained unchanged.
- Temporary controlled test unpublished after verification.

### Limitations

- Execution mode is `draft_plan_only`.
- Structural validation does not establish factual correctness.
- Research brief review and research-report approval are distinct.
- AGT-02 and AGT-03 support manual specialist-agent execution.
- AGT-04 supports manual evidence assessment and AGT-05 supports manual approval-gated creative planning. AGT-06 supports manual SEO draft preparation. AGT-07 supports synthetic-only validation; live analytics remains planned.
- The supervisor itself does not dispatch tasks or generate scripts.
- The plan does not authorize publication.
- Provider reasoning is not persisted in application plan records;
  n8n execution-data retention remains an operational consideration.
- Imported workflows require local profile and credential configuration.

## AGT-02 | Research Agent

**Status:** Implemented and tested

**Export:** `workflows/agents/AGT-02-research-agent.json`

**Workflow ID:** `aUzNC34KtYu1CuRN`

### Nodes (Execution Order)

1. When clicking Execute workflow
2. Set Research Agent Config
3. Create Research Agent Run
4. Load Research Agent Context
5. Build Research Agent Request
6. Request Research Agent Report
7. Validate Research Agent Report
8. Save Research Agent Report
9. Update Research Agent Run Metadata
10. Verify Research Agent Run Completion

### Database

- `public.research_agent_runs`
- `public.research_agent_reports`
- Migration: `011_create_research_agent.sql`

### Implementation

- Selects the latest completed supervisor plan for the channel profile.
- Loads the AGT-02 task assignment and original research brief.
- Rejects ineligible plans and rejected research briefs.
- Uses Groq with `openai/gpt-oss-120b`.
- Uses strict JSON Schema structured output.
- Prompt and report version: `research_agent_v1`.
- Generates a research summary, source assessments, research gaps
  and editorial recommendations.
- Validates the source assessment count, source ordering, reference
  membership and non-empty reference arrays.
- Preserves original source evidence separately from model analysis.
- Marks generated analysis as an unverified draft.
- Persists one report per research agent run.
- Verifies report payload, source counts and token metadata.
- Integrates with SYS-01 automatic failure handling.
- Requires human review and does not authorize publication.

### Verified Successful Execution

- Execution ID: 160
- Research agent run ID: `23791794-5cac-4e0a-a28b-28c6499fb6aa`
- Research report ID: `34251c33-546e-401d-bfdd-141ae56c0317`
- Supervisor plan ID: `fcc3117e-0e97-4c78-8305-8c4a855b6536`
- Expected, saved and verified sources: 3
- Research gaps: 3
- Editorial recommendations: 4
- Prompt tokens: 1220
- Completion tokens: 900
- Total tokens: 2120
- Final status: completed
- Verification status: passed
- Review status: pending_review

### Verified Validation Failure and Recovery

- Execution ID: 172
- Research agent run ID: `c1903673-f2d6-46d6-9ea6-9076514e918d`
- Failed stage: Validate Research Agent Report
- Cause: an editorial recommendation contained an empty source_refs array.
- The validator rejected the report before persistence.
- The prompt was strengthened to require non-empty, unique,
  evidence-linked source references.
- Structural validation requirements were not relaxed.
- The failed manual execution initially remained running in PostgreSQL.
- A targeted manual recovery marked only that run as failed after
  confirming that no report had been saved.
- Automated stale-run recovery remains planned.

### Verified Full Workflow Re-execution

- Research agent run ID: `8d2277d1-ec98-4910-b3ca-61d9892a058c`
- Research report ID: `539a5fb8-d7ff-4fec-a799-27a770ad006d`
- Expected, saved and verified sources: 3
- Research gaps: 3
- Editorial recommendations: 3
- Prompt tokens: 1297
- Completion tokens: 879
- Total tokens: 2176
- Final status: completed
- Verification status: passed
- Review status: pending_review

### Verified Controlled Failure

- Execution ID: 170
- Failed run ID: `6b3e041c-1f75-437f-b093-7b020c77c9b6`
- Error log ID: `de15a98d-8f95-4e8c-aacb-be4c3f8ad175`
- Failed stage: Force Controlled Failure
- Final status: failed
- PostgreSQL verification confirmed matching execution IDs.
- Successful execution 160 remained unchanged.
- Temporary controlled test unpublished after verification.

### Limitations

- Research analysis uses existing curated evidence only.
- External source discovery and retrieval are not implemented.
- Validation covers structure and references, not factual accuracy.
- Generated summaries may overstate claims and require human review.
- Independent source verification and automated fact-checking are not performed.
- Manual execution does not change supervisor dispatch status.
- AGT-03 requires a separately recorded human research-report approval.
- Automatic orchestration and publishing remain planned.
- n8n execution-data retention and stale-run recovery remain pending.

## AGT-03 | Scriptwriter Agent

**Status:** Implemented and tested

**Export:** `workflows/agents/AGT-03-scriptwriter-agent.json`

**Workflow ID:** `T2CgPkBjcuMswYGb`

### Nodes (Execution Order)

1. When clicking Execute workflow
2. Set Scriptwriter Config
3. Create Scriptwriter Agent Run
4. Load Approved Scriptwriter Context
5. Build Scriptwriter Request
6. Request Scriptwriter Script
7. Validate Scriptwriter Script
8. Save Scriptwriter Script
9. Update Scriptwriter Run Metadata
10. Verify Scriptwriter Run Completion

### Database

- `public.research_agent_report_reviews`
- `public.scriptwriter_agent_runs`
- `public.scriptwriter_agent_scripts`
- Migration: `012_create_scriptwriter_agent.sql`

### Human Research Approval Gate

- Requires an explicit, approved research-report review.
- Records reviewer identifier, decision, review notes and reviewed timestamp.
- Preserves the reviewed research report as a JSONB snapshot.
- Verifies that the current report matches the approved snapshot.
- Enforces the approved decision through database relationships.
- The n8n application role has read-only access to review records.
- Approval authorizes draft script generation only.
- Reviewer identity is manually supplied; authenticated review UI remains planned.

### Implementation

- Loads the approved research report and completed upstream context.
- Loads the AGT-03 assignment from the supervisor plan.
- Uses original curated source evidence as the factual basis.
- Excludes unverified model analysis from factual source material.
- Uses Groq with `openai/gpt-oss-120b`.
- Uses strict JSON Schema structured output.
- Prompt and script version: `scriptwriter_v1`.
- Generates timed segments, narration, on-screen text and source-linked claims.
- Validates exact claim-text membership in the associated segment.
- Validates segment durations, estimated speaking speed and source references.
- Persists one draft script per scriptwriter run.
- Checks saved payload, segment counts, claim counts and provider metadata.
- Integrates with SYS-01 automatic failure handling.
- Preserves pending fact-check and human script review requirements.
- Exports profile and research review UUIDs as configurable placeholders.

### Verified Validation Failure and Recovery

- Execution ID: 175
- Failed run ID: `8c57752c-d55b-41fa-9d54-ecdf7d9a11c4`
- Failed stage: Validate Scriptwriter Script
- Cause: generated claim text did not occur verbatim in its segment.
- The validator rejected the response before script persistence.
- The prompt was strengthened to require exact claim-text extraction
  and clearly labeled fictional examples.
- The failed manual execution initially remained running.
- Targeted manual recovery marked the exact run as failed.
- Validation requirements were not relaxed.

### Verified Successful Execution

- Execution ID: 180
- Scriptwriter run ID: `45f70170-f21d-4739-8a15-2bda23c7f5e3`
- Script ID: `1b56dbb0-c9ec-4bf3-a738-9c097d83bf00`
- Estimated duration: 45 seconds
- Expected, saved and verified segments: 4
- Expected, saved and verified claim records: 4
- Total tokens: 2684
- Final status: completed
- Verification status: passed
- Script review status: pending_review

### Verified Controlled Failure

- Initial test execution 184 exposed a missing research-agent CTE
  in the modified error-handler query.
- The full error-handler query was corrected and the stale test run
  was manually recovered.
- Successful controlled failure execution ID: 186
- Failed run ID: `34e3f19d-31c5-4580-b56d-37e4d749ee71`
- Error log ID: `fff22cd1-1f92-4a3b-bf7f-9a0448e71bc4`
- Failed stage: Force Controlled Failure
- Final status: failed
- PostgreSQL verification confirmed matching execution IDs.
- The successful scriptwriter run remained unchanged.
- The temporary controlled test was unpublished.

### Verified Full Workflow Re-execution

- Scriptwriter run ID: `07ab7843-d45b-4abc-a8b7-52e1696ceb2b`
- Script ID: `b64a8234-d89e-47f4-90e5-c1c91472e661`
- Research review ID: `cf47d4e1-6391-4ad2-9442-0b83c19da786`
- Research report ID: `539a5fb8-d7ff-4fec-a799-27a770ad006d`
- Supervisor plan ID: `fcc3117e-0e97-4c78-8305-8c4a855b6536`
- Topic: Why AI Can Sound Confident and Still Be Wrong
- Content format: shorts
- Estimated duration: 45 seconds
- Expected, saved and verified segments: 4
- Expected, saved and verified claim records: 3
- Narration words: 133
- Estimated speaking speed: 177 WPM
- Prompt tokens: 1279
- Completion tokens: 1211
- Total tokens: 2490
- Final status: completed
- Verification status: passed
- Script status: unverified_draft
- Script review status: pending_review
- Publication authorized: false

### Export Verification

- All ten nodes and workflow connections verified.
- Research approval conditions and snapshot checks verified.
- Central error-handler reference and eight run-table updates verified.
- Always Output Data enabled for database completion guards.
- Profile and research review UUID placeholders verified.
- Secret pattern scan passed.
- Temporary test workflows remain unpublished and excluded.

### Limitations

- Validation covers structure, timing and source references only.
- Factually unsupported narration and incomplete claim extraction
  can remain in a structurally valid draft.
- AGT-04 receives complete narration, on-screen text and registered
  claims for assessment. Complete factual claim detection is not guaranteed.
- Human research approval does not constitute script approval.
- Estimated duration is not measured voiceover duration.
- The final test exceeded the requested narration word range but
  remained within the current speaking-speed validation limit.
- Long-form generation remains untested.
- Automatic task dispatch, authenticated review UI, script approval
  and publication remain pending.
- Automated stale-run recovery and execution-data retention remain pending.

## AGT-04 | Fact-checking Agent

**Status:** Implemented and tested

**Export:** `workflows/agents/AGT-04-fact-checking-agent.json`

**Workflow ID:** `S9Hjb7UKLhIf6t7q`

### Nodes (Execution Order)

1. When clicking Execute workflow
2. Set Fact Check Config
3. Create Fact Check Agent Run
4. Load Fact Check Context
5. Build Fact Check Request
6. Request Fact Check Report
7. Validate Fact Check Report
8. Save Fact Check Report
9. Update Fact Check Run Metadata
10. Verify Fact Check Run Completion

Reusable input branch:

- Receive Fact-checking Request
- Validate Fact-checking Input
- Create Fact Check Agent Run (shared execution path)

Total workflow nodes: 12.

### Database

- `public.fact_check_agent_runs`
- `public.fact_check_agent_reports`
- Migration: `013_create_fact_check_agent.sql`

### Implementation

- Selects a completed scriptwriter run with a pending-review script.
- Verifies the upstream human research approval and report snapshot.
- Preserves the selected original or revised script payload snapshot for each assessment run.
- Loads the AGT-04 assignment from the supervisor plan.
- Verifies source IDs, URLs, original claims, summaries and limitations.
- Uses original curated evidence separately from generated interpretations.
- Uses Groq with `openai/gpt-oss-120b`.
- Uses strict JSON Schema structured output.
- Prompt and report version: `fact_check_agent_v1`.
- Reviews registered claims, full narration and on-screen text.
- Requests detection of additional unregistered factual assertions.
- Validates registered claim coverage and segment review coverage.
- Assigns deterministic identifiers to detected unregistered claims.
- Records limited terminal-period normalization in an audit log.
- Calculates verdict counts and recommendations deterministically.
- Recalculates verdict counts and recommendations in PostgreSQL.
- Persists one assessment report per fact-check run.
- Verifies saved payload, segment counts, claim counts and token usage.
- Integrates with SYS-01 automatic failure handling.

### Evidence Assessment Scope

The assessment scope is `supplied_evidence_only`.

The agent compares draft script statements with supplied source
evidence. It does not independently retrieve or inspect external
source documents.

### Claim Verdicts

| Verdict | Meaning |
|---|---|
| supported | Supplied evidence directly supports the statement |
| partially_supported | Evidence supports only part of the statement or requires qualification |
| unsupported | Supplied evidence does not support the assertion |
| contradicted | Supplied evidence explicitly conflicts with the assertion |
| not_verifiable | Available evidence cannot resolve the assertion |

### Deterministic Recommendations

- `additional_research_required` when unsupported or not-verifiable
  claims exist.
- `revision_required` when unresolved contradictions, partial support,
  unregistered claims, normalization records, editorial warnings or
  segment revisions remain, subject to the preceding rule.
- `ready_for_human_review` when neither preceding condition applies.

These recommendations do not constitute human fact-check approval.

### Verified Initial Execution

- Execution ID: 191
- Fact-check run ID: `ced0019a-7ed8-44b2-9913-736fa5b41da7`
- Report ID: `6d5cec37-bd74-4bbb-994f-64961a5c0381`
- Script ID: `b64a8234-d89e-47f4-90e5-c1c91472e661`
- Research sources: 3
- Expected, saved and verified segments: 4
- Registered claims: 3
- Detected unregistered claims: 2
- Expected, saved and verified assessment records: 5
- Model-supported claims: 3
- Not-verifiable claims: 2
- Normalization records: 1
- Editorial warnings: 2
- Segments requiring revision: 1
- Prompt tokens: 1830
- Completion tokens: 1290
- Total tokens: 3120
- Recommendation: additional_research_required
- Final status: completed
- Verification status: passed
- Review status: pending_review

### Validation and Recovery Evidence

- A PostgreSQL JSON extraction operator mismatch was encountered
  during context loading.
- Text extraction was corrected before continuing the same run.
- The initial model response added a terminal period to one extracted
  unregistered claim.
- The validator accepted the claim only after removing the added
  terminal period and confirming exact substring membership.
- Original and normalized claim text were preserved in the audit log.
- A model verdict appeared inconsistent with supplied S3 evidence.
- A segment narrative review also contained an inconsistent claim count.
- These semantic issues require human review.

### Verified Controlled Failure

- Execution ID: 200
- Failed run ID: `b6b266c4-cc8d-44c3-83ef-f4b30dd1f2e6`
- Error log ID: `dc7d4ac0-597a-482c-a872-9b3247bd1e0c`
- Failed stage: Force Controlled Failure
- Final status: failed
- PostgreSQL verification confirmed matching execution IDs.
- The successful execution 191 report remained unchanged.
- The temporary controlled-error workflow was unpublished.

### Verified Full Workflow Re-execution

- Execution ID: 202
- Fact-check run ID: `4c6b47dd-5905-4d1f-bfc6-ad9c0d95c51f`
- Report ID: `7acaa6c1-5701-4af2-8b30-509add2dc1b9`
- Script ID: `b64a8234-d89e-47f4-90e5-c1c91472e661`
- Research sources: 3
- Expected, saved and verified segments: 4
- Registered claims: 3
- Detected unregistered claims: 1
- Expected, saved and verified assessment records: 4
- Model-supported claims: 3
- Not-verifiable claims: 1
- Normalization records: 0
- Editorial warnings: 0
- Segments requiring revision: 1
- Prompt tokens: 1830
- Completion tokens: 1080
- Total tokens: 2910
- Recommendation: additional_research_required
- Final status: completed
- Verification status: passed
- Assessment status: unverified_ai_assessment
- Review status: pending_review
- Independent source verification: false
- Fact-check approved: false
- Downstream dispatch authorized: false
- Publication authorized: false

### Revision-aware Integration

AGT-04 supports the original V1 script and separately persisted
V2 and V3 revisions through the revision-aware workflow. The current workflow has twelve nodes, including a reusable sub-workflow input branch.

Configuration:

- `script_revision_id = original` selects version 1.
- A matching revision UUID selects version 2 or version 3.
- Invalid or unmatched revision selectors cannot fall back to
  the original script.
- The revision UUID is represented by
  `REPLACE_WITH_SCRIPT_REVISION_UUID` in repository exports.
- Migration `014_create_script_revision.sql` provides the revision
  reference. Migrations 015 and 016 provide human review and V3 lineage.
- Existing fact-check reports and original script snapshots
  remain unchanged.
- The selected script snapshot, revision identity, research
  lineage and approval restrictions are checked throughout
  the workflow.
- Version identity is propagated into the assessment report
  and verified during persistence and completion.
- The prompt and report version remain `fact_check_agent_v1`.

#### Revision-aware execution evidence

| Execution | Script version | Verified segments | Registered claims | Unregistered claims | Supported | Unsupported | Not verifiable | Recommendation | Total tokens |
|---|---|---|---|---|---|---|---|---|---|
| 226 | 2 | 4 | 3 | 2 | 3 | 2 | 0 | additional_research_required | 3063 |
| 235 | 1 | 4 | 3 | 2 | 3 | 0 | 2 | additional_research_required | 3287 |
| 243 | 2 | 4 | 3 | 1 | 4 | 0 | 0 | revision_required | 3100 |

- All three executions completed with final verification passed.
- The same original script was assessed independently of its
  separately persisted revision.
- Database checks confirmed matching script snapshots, report
  version linkage and preserved safety gates for all three runs.
- The V1 regression test identified a UUID casting issue.
  Selection was corrected by validating the text selector
  before UUID conversion.
- Subsequent V1 and V2 executions completed successfully.
- Invalid revision selection returned no eligible run
  (`[{}]` with Always Output Data enabled).
- The individual invalid-selector outputs were not separately
  retained in the supplied execution evidence.

#### Revision-aware controlled failure

- Execution ID: 250
- Failed run ID: `f6ec6807-c296-48b1-8b43-976dfa2d6ba9`
- Error log ID: `2a0fb274-a01e-481a-9fdb-0c6796bb1c5d`
- Failed stage: Force Controlled Failure
- Final status: failed
- Database verification confirmed the failed run retained
  its version 2 revision reference.
- The central error handler required no modification.
- The controlled-error workflow was subsequently unpublished.

#### Assessment limitations and approval restrictions

Repeated assessments of the same version 2 script produced
different findings. Execution 226 flagged statements within
a fictional illustrative example as unsupported, indicating
possible semantic false positives. Execution 243 classified
all assessed claims as supported but retained an unregistered
claim, editorial warnings and a segment revision requirement.

These results demonstrate technical workflow completion,
not independent factual verification or editorial approval.

AI assessment reports retain pending-review status and false
approval flags. Human decisions are stored separately from AI reports.
Downstream dispatch and publication remain unauthorized.

At the V1/V2 milestone, further revisions and human fact-check
approval were pending. See the V3 integration section below.

#### Integration export verification

- Ten workflow nodes and connections verified.
- Revision-aware database and JavaScript guards checked.
- Original and revision selector portability verified.
- UUID casting correction verified.
- Groq credential reference and secret pattern scan passed.
- SCR-04 configuration isolation verified.
- Central error handler confirmed unchanged.
- Temporary test workflows remain excluded.
- Export JSON readback passed.

### Export Verification

- Ten nodes and expected workflow connections verified.
- Database completion guard configuration verified.
- Research approval and script snapshot checks verified.
- Claim assessment and verdict reconciliation configuration checked.
- Groq Bearer Auth credential reference verified.
- SYS-01 error-handler reference verified.
- All nine run-table updates supported at the AGT-04 milestone were verified in SYS-01.
- Profile and script UUID placeholders verified.
- Known secret pattern scan passed.
- Temporary test workflows unpublished and excluded.

### Limitations

- Model-generated factual assessments remain subject to human review.
- Independent external source retrieval is not implemented.
- The same input script produced different unregistered claim counts
  across executions 191 and 202.
- Structural validation ensures registered claim coverage but cannot
  guarantee discovery of all additional factual statements.
- Deterministic verdict recounting does not establish factual correctness.
- Semantic inconsistencies may remain in generated explanations.
- Assessment recommendations remain sensitive to model output variability.
- Supplied-evidence human fact-check approval is recorded separately
  from AI assessments. Independent verification and script approval
  remain pending.
- Downstream authorization flags must be enforced by future workflows.
- Automatic specialist-agent dispatch remains unavailable.
- Long-form assessment remains untested.
- Automated stale-run recovery and execution-data retention remain pending.

## SCR-04 | Script Revision

**Status:** Implemented and Tested

**Export:** `workflows/scripts/SCR-04-script-revision.json`

**Trigger:** Manual

**Error Workflow:** SYS-01 Central Error Handler

**Provider:** Groq

**Model:** `openai/gpt-oss-120b`

**Prompt Version:** `script_revision_v1`

### Purpose

Create a new draft script version using linked fact-check
findings while preserving the original script, research
approval lineage, evidence references and review restrictions.

### Nodes (Execution Order)

1. Manual Trigger
2. Set Script Revision Config
3. Create Script Revision Run
4. Load Script Revision Context
5. Build Script Revision Request
6. Request Revised Script
7. Validate Revised Script
8. Save Script Revision
9. Update Script Revision Run Metadata
10. Verify Script Revision Completion

### Database

- Migration: `014_create_script_revision.sql`
- `public.script_revision_runs`
- `public.script_revision_reports`
- `public.script_revisions`

Migration 014 also adds a nullable `script_revision_id`
reference to `public.fact_check_agent_runs`, now used by
AGT-04 for revision-aware fact-checking.

### Input Eligibility

- Completed original scriptwriter run.
- Approved human research review.
- Matching research-report snapshot.
- Original script awaiting review.
- Completed fact-check reports matching the input snapshot.
- Eligible revision or additional-research recommendations.
- For V1-to-V2: original version 1 with no existing version 2.
- For V2-to-V3: completed V2, exact parent snapshot, a linked
  human revision-required decision and no existing version 3.

### Revision Processing

- Captures the selected input script snapshot (V1 or V2).
- Links eligible fact-check report snapshots.
- Reconciles repeated claim assessments across reports.
- Assigns finding identifiers to actionable statements.
- Detects conflicting verdicts for identical statements.
- Sends targeted segments and curated evidence to Groq.
- Uses strict structured JSON output.
- Restricts registered claim text to supplied evidence claims.
- Preserves unchanged segments through deterministic merging.
- Retains original segment order, timing and roles.
- Rebuilds claim identifiers for the revised script.
- Records finding coverage and segment-level changes.
- Records Unicode normalization and pacing warnings.
- Requires a fresh fact-check for revised claims.

### Persistence and Integrity

- Stores V2 and V3 separately from the original script.
- Preserves the original script and linked evidence.
- Enforces unique script version numbers.
- Checks saved payload and change-log equality.
- Revalidates research approval and report snapshots.
- Reconciles segment, claim, finding and report counts.
- Checks provider response metadata and token totals.
- Restricts completion updates to running records.
- Requires successful final verification.

### Verified Revision Execution

| Property | Result |
|---|---|
| n8n execution ID | 205 |
| Run status | completed |
| Verification status | passed |
| Input version | 1 |
| Output version | 2 |
| Content format | Shorts |
| Linked fact-check reports | 2 |
| Source references | 3 |
| Claim assessments examined | 9 |
| Distinct assessed statements | 6 |
| Revision findings | 3 |
| Findings covered | 3 |
| Revised segments | SEG-02, SEG-04 |
| Preserved segments | SEG-01, SEG-03 |
| Saved segments | 4 |
| Verified segments | 4 |
| Saved claims | 3 |
| Verified claims | 3 |
| Change-log entries | 2 |
| Narration words | 113 |
| Estimated duration | 45 seconds |
| Estimated words per minute | 151 |
| Pacing warnings | 2 |
| Normalization entries | 0 |
| Prompt tokens | 1,914 |
| Completion tokens | 620 |
| Total tokens | 2,534 |
| Review status | pending_review |
| Publication authorized | false |

The successful execution was verified during stepwise
workflow development. Token metadata represents the successful
provider response and excludes earlier rejected responses.

### Validation and Recovery Evidence

Initial model responses returned only the affected segments,
while the initial validator expected every original segment.

The revision design was updated to request targeted changes
and reconstruct the complete script deterministically from
the original snapshot.

A subsequent validation rejected unsupported frequency
wording. The request prompt and structured output schema
were strengthened to restrict factual wording and require
a purely advisory takeaway.

The final response passed structural validation, source
reference checks and finding coverage reconciliation.

### Verified Controlled Failure

| Property | Result |
|---|---|
| n8n execution ID | 219 |
| Controlled test workflow | Failed as expected |
| Central Error Handler | Successful |
| Failed stage | Force Controlled Failure |
| Database run status | failed |
| Error log linkage | Verified |
| Revision created during failure | No |
| Existing completed revision | Preserved |

At the script revision milestone, SYS-01 supported ten application run tables. AGT-05 extended coverage to eleven and AGT-06 extends coverage to twelve.

### Export Verification

- Ten connected SCR-04 nodes verified.
- Three connected SYS-01 nodes verified.
- Error workflow reference verified.
- PostgreSQL completion guard configuration checked.
- Groq Bearer Auth credential reference checked.
- Channel profile UUID replaced with a portable placeholder.
- Original script UUID replaced with a portable placeholder.
- Secret pattern scan passed.
- JSON readback verification passed.
- Controlled error test unpublished.
- Temporary test workflows excluded from repository exports.

### Review and Publication Restrictions

The revised script remains an unverified draft.

- `fact_check_required`: true
- `automated_fact_checking`: false
- `human_review_required`: true
- `fact_check_approved`: false
- `downstream_dispatch_authorized`: false
- `publication_authorized`: false

Structural verification does not establish factual accuracy
or grant editorial approval.

### Known Limitations

- Current implementation supports V1-to-V2 and human-directed
  V2-to-V3 Shorts revision. V4 and later cycles remain pending.
- Revised-script reassessment through AGT-04 is implemented and tested; findings still require human resolution.
- Independent source verification remains pending.
- V3 human fact-check approval is recorded; separate script
  approval remains pending.
- The preserved hook has an estimated pace of 105 WPM.
- The redundant SEG-02 statement was removed in V3.
- V3 SEG-03 pacing improved from the preserved V2 example's
  estimated 215 WPM to 185 WPM, but still requires audio testing.
- Actual narration duration requires audio production testing.
- Automatic downstream dispatch remains disabled.
- Production retry accounting and concurrency hardening
  remain pending.

## Human Review and V3 Integration

**Status:** Implemented and tested for the recorded V3 Shorts path

### Database and Review Architecture

Migration 015 introduces:

- `public.script_fact_check_reviews`.
- `public.script_fact_check_review_reports`.
- Version-specific human review decisions.
- Exact reviewed-script and AI-report snapshots.
- Deferred constraint triggers validating review and report linkage.
- Unique review records for each original script and version.
- Superseded-version review protection.
- Read-only application-role access to human review tables.

Migration 016 extends script revision runs with:

- `input_script_revision_id`.
- `human_review_id`.
- `human_review_decision`.
- Parent revision snapshot and review linkage validation.

Human decisions are recorded separately from AI assessments.
The application role cannot insert, update or delete human review records.

### V2 Human Review

The human reviewer requested revision after reviewing two completed
V2 fact-check reports.

| Property | Result |
|---|---|
| Reviewed script version | 2 |
| Decision | revision_required |
| Linked reports | 2 |
| Required changes | 2 |
| Script snapshot matches | true |
| Report snapshot integrity | verified |
| Publication authorized | false |

Required changes:

- Remove the redundant statement in SEG-02 while preserving the
  two original supported claims.
- Clarify the fictional example in SEG-03 and preserve its
  hypothetical context.

### SCR-04 Human-Review-Directed Revision

The revision request uses the recorded V2 human review and its exact
linked AI-report snapshots.

The workflow supports targeted changes, exact original claim wording
where required, deterministic segment merging and version-specific
persistence.

| Property | Result |
|---|---|
| n8n execution ID | 253 |
| Input version | 2 |
| Output version | 3 |
| Revision mode | human_review_directed |
| Run status | completed |
| Verification status | passed |
| Linked fact-check reports | 2 |
| Human-required changes | 2 |
| Verified changes | 2 |
| AI findings considered | 3 |
| Revised segments | SEG-02, SEG-03 |
| Preserved segments | SEG-01, SEG-04 |
| Exact original claim segment | SEG-02 |
| Verified segments | 4 |
| Verified registered claims | 3 |
| Narration words | 101 |
| Estimated duration | 45 seconds |
| Estimated words per minute | 135 |
| Pacing warnings | 3 |
| Normalization entries | 0 |
| Prompt tokens | 2001 |
| Completion tokens | 648 |
| Total tokens | 2649 |

Earlier rejected model responses demonstrated unsupported frequency
wording and unwanted extra causal wording. The exact-claim restriction
was strengthened before the successful response.

Token totals represent the accepted provider response, not all
earlier attempts.

### AGT-04 V3 Reassessment

The same AGT-04 workflow was extended to verify V3 lineage across
database and JavaScript nodes. The previous human review is linked
as revision provenance; it does not approve the new version.

| Property | Result |
|---|---|
| n8n execution ID | 264 |
| Script version | 3 |
| Run status | completed |
| Verification status | passed |
| Verified segments | 4 |
| Registered claims | 3 |
| Unregistered claims | 1 |
| Total assessed claims | 4 |
| Supported claims | 3 |
| Unsupported claims | 1 |
| Not-verifiable claims | 0 |
| Segments requiring revision | 1 |
| Normalization entries | 0 |
| Prompt tokens | 1905 |
| Completion tokens | 1171 |
| Total tokens | 3076 |
| AI recommendation | additional_research_required |
| AI report review status | pending_review |
| Independent source verification | false |

The AI flagged a hypothetical statement within the clearly labeled
fictional SEG-03 illustration as unsupported. The original model
verdict and recommendation were preserved for human adjudication.

### V3 Human Fact-Check Approval

The human reviewer accepted the three registered claims subject
to their existing evidence limitations and resolved U1 as a
hypothetical-context false positive.

Source assessments from the earlier human review were retained
because the source evidence snapshot was unchanged.

| Property | Result |
|---|---|
| Reviewed version | 3 |
| Decision | approved |
| Expected linked reports | 1 |
| Saved linked reports | 1 |
| Script snapshot matches | true |
| Report snapshot matches | true |
| Required changes | 0 |
| Fact-check approved in human decision | true |
| Independent source verification | false |
| Separate script approval required | true |
| Downstream dispatch authorized | false |
| Publication authorized | false |

The approval was stored in a separate human review record.
The historical AI assessment remains unchanged.

Database verification confirmed both V2 and V3 decisions,
their exact script and report snapshots, and SELECT-only
application permissions on the human review tables.

### Export Verification

- At the V3 integration milestone, SCR-04 and AGT-04 had ten connected nodes each. AGT-04 subsequently gained two reusable input nodes.
- Human review and parent revision database guards verified.
- Version-aware JavaScript configuration verified.
- Groq Bearer Auth credential references verified.
- Portable configuration placeholders applied.
- Embedded-secret pattern and live application UUID scans passed.
- Export JSON validation and readback passed.
- Central Error Handler confirmed unchanged.
- Controlled Error Test and temporary Groq test remain unpublished
  and excluded from repository exports.

### Remaining Restrictions and Limitations

- V3 approval covers supplied-evidence fact-check review only.
- Independent external source verification remains pending.
- Separate script approval was pending at this stage and is now recorded through APR-02. Production authorization remains pending.
- Automatic specialist-agent dispatch remains disabled.
- V4 and later revision cycles are not implemented.
- SEG-03 estimated narration pacing is 185 WPM and requires audio testing.
- Do not automatically reassess the approved V3 script; post-approval
  reassessment and approval-supersession policy remain to be designed.
- Existing live V1/V2 execution and controlled-failure evidence predates
  the V3 integration.
- V3 success was verified during stepwise workflow development.
- A new V3-specific controlled failure and clean full-workflow
  regression across all three versions were not performed after
  this integration.

## APR-02 — Script Approval

**Status:** Implemented and tested for the recorded V3 Shorts draft.

**Export:** `workflows/approvals/APR-02-script-approval.json`

**Workflow ID:** `iaPFzPVNUfEvbukF`

**Execution mode:** Manual, read-only approval gate.

**Activation:** Inactive.

### Responsibilities

- Load a script candidate with an approved human fact-check review.
- Verify the selected script version and stored approval snapshots.
- Preserve the historical script and AI assessment records.
- Report the current human editorial approval decision.
- Authorize creative planning only after separate human script approval.
- Keep automatic dispatch and publication authorization disabled.

### Workflow Nodes

1. Manual Trigger
2. Set Script Approval Config
3. Load Script Approval Context
4. Verify Script Approval Gate

### Database Integration

Migration `017_create_script_approval.sql` introduces:

- `script_approval_decisions`
- `script_approval_candidates`
- `script_creative_approval_gate`
- Database validation of version-specific approval snapshots.

The application role has SELECT-only access to all three objects.
Human editorial decisions are recorded through a separate privileged
database transaction. The workflow cannot create its own approval.

The approval gate checks the exact script, human fact-check review
and linked report identities. It does not authorize publication.

### Recorded V3 Execution Evidence

| Verification | Result |
|---|---|
| Script version | 3 |
| Content format | shorts |
| Estimated duration | 45 seconds |
| Narration words | 101 |
| Segments | 4 |
| Registered claims | 3 |
| Linked fact-check reports | 1 |
| Pre-approval gate status | pending_human_approval |
| Pre-approval creative planning | false |
| Human editorial decision | approved |
| Approval scope | creative_planning_only |
| Approval snapshot matches | true |
| Post-approval gate status | approved_for_creative_planning |
| Post-approval verification | passed |
| Creative planning authorized | true |
| Automatic dispatch authorized | false |
| Publication authorized | false |

### Export Verification

- Four workflow nodes and their connections validated.
- Central Error Handler reference validated.
- Parameterized read-only database query validated.
- PostgreSQL credential reference validated.
- Portable application UUID placeholders applied.
- Secret pattern scan and live application UUID scan passed.
- Export JSON readback passed.
- Temporary Controlled Error Test remains unpublished.

### Restrictions and Testing Limitations

- Approval permits creative planning only.
- AGT-05 consumes the implemented creative approval gate. Media generation remains unauthorized.
- Independent external source verification has not been performed.
- Actual narration duration has not been measured.
- SEG-03 estimated narration pacing is 185 WPM.
- Source limitations and fictional example labels must be preserved.
- On-screen text readability requires further production review.
- Rejected, revision-required and mismatched-ID branches have not
  been separately exercised through live executions.
- Approval supersession, revocation and automatic dispatch remain
  outside the implemented scope.

## AGT-05 | Creative Agent

**Status:** Implemented and tested for the approved V3 Shorts path.

**Export:** `workflows/agents/AGT-05-creative-agent.json`

**Workflow ID:** `3agpBh35X686gKNR`

**Provider:** Groq

**Model:** `openai/gpt-oss-120b`

**Prompt version:** `creative_agent_v1`

**Execution:** Manual; creative planning only.

### Responsibilities

- Consume the APR-02 creative approval gate.
- Validate the selected script version and AGT-05 supervisor task.
- Preserve original narration, timing, claims and evidence.
- Generate a visual concept and coherent vertical style guide.
- Produce one storyboard scene per approved script segment.
- Record planned asset requirements and licensing uncertainty.
- Normalize overlay layout instructions without rewriting approved text.
- Preserve unverified model proposals and review warnings.
- Record provider response metadata and token usage.
- Persist and verify a separate creative plan.

### Workflow Nodes

1. Manual Trigger
2. Set Creative Agent Config
3. Create Creative Agent Run
4. Load Approved Creative Context
5. Build Creative Agent Request
6. Request Creative Plan
7. Validate Creative Plan
8. Save Creative Plan
9. Update Creative Agent Run Metadata
10. Verify Creative Agent Completion

### Database Integration

Migration `018_create_creative_agent.sql` introduces:

- `creative_agent_eligible_context`
- `creative_agent_runs`
- `creative_agent_plans`

Database triggers validate eligible context, script snapshot integrity,
scene coverage, asset counts and run completion.

The application role has SELECT-only access to eligible context,
SELECT and INSERT on creative plans, and restricted column-level
UPDATE permissions on run execution metadata.

Human approval records remain read-only for the application role.

### Verified Successful Execution

| Property | Result |
|---|---|
| Execution ID | 277 |
| Script version | 3 |
| Content format | shorts |
| Aspect ratio | 9:16 |
| Estimated duration | 45 seconds |
| Expected, saved and verified scenes | 4 |
| Expected, saved and verified asset requirements | 12 |
| Original registered claims | 3 |
| Source evidence records | 3 |
| Review warnings | 8 |
| Normalization entries | 16 |
| Prompt tokens | 1794 |
| Completion tokens | 1903 |
| Total tokens | 3697 |
| Approval snapshot matches | true |
| Run status | completed |
| Verification status | passed |
| Review status | pending_review |
| Media generation authorized | false |
| Automatic dispatch authorized | false |
| Publication authorized | false |

The model proposed an unverified font licensing claim, a paid-tool
suggestion, alternate on-screen wording and a potentially misleading
verification-style icon.

These proposals are retained as unverified draft material with
deterministic review warnings and production restrictions. Approved
narration, timing, claims, source evidence and on-screen text are preserved.

### Verified Controlled Failure

| Property | Result |
|---|---|
| Execution ID | 285 |
| Failed stage | Force Controlled Failure |
| Run status | failed |
| Central Error Handler | Successful |
| Error-log linkage | Verified |
| Approval snapshot | Preserved |
| Creative plan created by failed run | No |

At the AGT-05 milestone, SYS-01 supported eleven application run tables. AGT-06 subsequently extends coverage to twelve.

### Export Verification

- Ten connected AGT-05 nodes validated.
- Existing eleven-table SYS-01 handler configuration verified.
- PostgreSQL and Groq credential references verified.
- Portable profile and approval UUID placeholders applied.
- Secret pattern and live application UUID scans passed.
- Export JSON readback passed.
- Controlled Error Test and temporary Groq test excluded.

### Restrictions and Testing Limitations

- Creative plans remain unverified drafts requiring human review.
- Visual quality and semantic correctness have not been established.
- Asset licensing, actual audio timing and text readability remain unverified.
- No actual assets or media files were generated.
- Long-form creative planning is not implemented.
- Warning detection is heuristic and does not establish factual accuracy.
- Independent source verification has not been performed.
- Successful execution was verified during stepwise development.
- A new clean full-workflow regression and separate invalid-approval
  snapshot tests remain outstanding.
- Creative planning authorization does not authorize production,
  automatic dispatch or publication.

## AGT-06 | SEO Agent

**Status:** Implemented and tested for the recorded V3 Shorts path.

**Export:** `workflows/agents/AGT-06-seo-agent.json`

**Workflow ID:** `QThRyZBAckudWz4L`

**Provider:** Groq

**Model:** `openai/gpt-oss-120b`

**Prompt version:** `seo_agent_v1`

**Execution:** Manual; SEO planning only.

### Responsibilities

- Require an eligible approved script and completed AGT-05 draft.
- Validate the exact approval context and assigned supervisor task.
- Preserve script lineage, research evidence and source limitations.
- Generate a primary keyword, title and two alternative titles.
- Enforce the assigned 100-character title limit.
- Enforce the assigned 150-character cited description limit.
- Generate 10–12 unique tags and up to three hashtags.
- Append the approved description source URL deterministically.
- Preserve original model proposals and title normalization records.
- Record optimization recommendations as unverified proposals.
- Prevent media generation, automatic dispatch and publication.

### Workflow Nodes

1. Manual Trigger
2. Set SEO Agent Config
3. Create SEO Agent Run
4. Load SEO Planning Context
5. Build SEO Agent Request
6. Request SEO Metadata
7. Validate SEO Metadata
8. Save SEO Metadata
9. Update SEO Agent Run Metadata
10. Verify SEO Agent Completion

### Database Integration

Migration `019_create_seo_agent.sql` introduces:

- `seo_agent_eligible_context`
- `seo_agent_runs`
- `seo_agent_metadata`

The eligibility view requires a completed creative run, exact
approval context and the assigned AGT-06 supervisor dependency.

The linked creative plan remains pending visual review. Its completed
workflow status does not establish human creative approval.

Database triggers validate execution context, immutable run identity,
metadata lineage, source attribution, title and description limits,
unique tag counts and run completion.

The application role has SELECT-only access to eligible context,
SELECT and INSERT on SEO run and metadata tables, and restricted
column-level UPDATE access to execution metadata.

### Verified Successful Execution

| Property | Result |
|---|---|
| Execution ID | 290 |
| Script version | 3 |
| Content format | shorts |
| Primary keyword | AI hallucination |
| Title characters | 63 |
| Description characters | 131 |
| Expected, saved and verified tags | 12 |
| Alternative titles | 2 |
| Hashtags | 3 |
| Original evidence sources | 3 |
| Assigned evidence sources | 2 |
| Description citation reference | S3 |
| Optimization recommendations | 2 |
| Title normalization entries | 1 |
| Review warnings | 5 |
| Prompt tokens | 1655 |
| Completion tokens | 460 |
| Total tokens | 2115 |
| Approval snapshot matches | true |
| Metadata snapshot matches | true |
| Run status | completed |
| Verification status | passed |
| Review status | pending_review |
| Creative plan approved | false |
| SEO metrics verified | false |
| Media generation authorized | false |
| Automatic dispatch authorized | false |
| Publication authorized | false |

The original proposed title included an unsupported frequency term
("often"). The validator replaced it with a title constructed from
the contextual primary keyword and approved script title.

The original proposal and normalization reason are retained.

The description includes the original NIST source URL from S3.
The full source evidence snapshot preserves S1, S2 and S3, while
the assigned metadata evidence references are S1 and S3.

### Verified Controlled Failure

| Property | Result |
|---|---|
| Execution ID | 298 |
| Failed stage | Force Controlled Failure |
| Run status | failed |
| Central Error Handler | Successful |
| Error-log linkage | Verified |
| Approval snapshot | Preserved |
| SEO metadata created by failed run | No |

At the AGT-06 milestone, SYS-01 supported twelve application run tables. The previous eleven
error-handling integrations were preserved and verified.

### Export Verification

- Ten connected AGT-06 nodes validated.
- Database approval and completion safeguards checked.
- PostgreSQL and Groq credential references verified.
- Profile, script approval and creative plan UUID placeholders applied.
- Known secret pattern and live application UUID scans passed.
- Export JSON readback passed.
- Temporary controlled-error and Groq test workflows excluded.

### Restrictions and Testing Limitations

- Metadata remains an unverified draft requiring human review.
- Keywords and tags are relevance-based recommendations.
- Search volume, competition, CTR and ranking are not verified.
- Title wording validation is heuristic, not independent fact-checking.
- Optimization recommendations do not modify approved script content.
- Creative visual review, licensing and actual audio timing remain pending.
- Successful execution was verified during stepwise development.
- A clean full-workflow regression and separate invalid-approval
  execution tests remain outstanding.
- No media generation, automatic dispatch or publication is authorized.

## AGT-07 | Analytics Agent

**Status:** Partially Implemented — Synthetic-Tested

**Export:** `workflows/agents/AGT-07-analytics-agent.json`

**Workflow ID:** `sNEMVAA8jU4Gk1kt`

**Analysis scope:** `synthetic_test_only`

### Responsibilities

- Load administrator-created synthetic analytics snapshots.
- Calculate deterministic metrics using PostgreSQL.
- Preserve undefined ratios for zero-view records.
- Reconcile record-level and aggregate metrics.
- Request structured qualitative interpretations from Groq.
- Preserve original model proposals and normalization records.
- Save test-only findings and hypothetical recommendations.
- Prevent production analytics, dispatch and publication authorization.

### Workflow Nodes

1. Manual Trigger
2. Set Analytics Agent Config
3. Create Analytics Agent Run
4. Load Analytics Context
5. Build Analytics Agent Request
6. Request Analytics Report
7. Validate Analytics Report
8. Save Analytics Report
9. Update Analytics Agent Run Metadata
10. Verify Analytics Agent Completion

### Database Integration

Migration `020_create_analytics_agent.sql` introduces:

- `analytics_agent_input_snapshots`
- `analytics_agent_eligible_context`
- `analytics_agent_runs`
- `analytics_agent_reports`

Administrator-created fixtures are read-only to the application role.
Run and report storage uses restricted permissions and snapshot
integrity validation. PostgreSQL calculates numeric observations
independently of the language model.

### Verified Successful Execution

| Property | Result |
|---|---|
| Execution ID | 301 |
| Data origin | synthetic_test_fixture |
| Expected, saved and verified records | 4 |
| Expected, saved and verified findings | 4 |
| Expected, saved and verified recommendations | 3 |
| Synthetic total views | 4000 |
| Synthetic watch time in seconds | 86800 |
| Synthetic total interactions | 240 |
| Average watch seconds per view | 21.70 |
| Interactions per 100 views | 6.00 |
| Zero-view records | 1 |
| Undefined ratios preserved | true |
| Normalization entries | 9 |
| Review warnings | 7 |
| Prompt tokens | 1340 |
| Completion tokens | 699 |
| Total tokens | 2039 |
| Input snapshot matches | true |
| Report snapshot matches | true |
| Metric reconciliation | Passed |
| Run status | completed |
| Verification status | passed |
| Review status | pending_review |
| Test only | true |
| Live data verified | false |
| Production analytics authorized | false |
| Growth recommendations authorized | false |
| Automatic dispatch authorized | false |
| Publication authorized | false |

All numeric results originate from fabricated test records.
They do not represent actual channel or audience performance.

### Verified Controlled Failure

| Property | Result |
|---|---|
| Execution ID | 311 |
| Failed stage | Force Controlled Failure |
| Run status | failed |
| Central Error Handler | Successful |
| Error-log linkage | Verified |
| Input snapshot | Preserved |
| Report created by failed run | No |

At the AGT-07 milestone, SYS-01 supported thirteen application run tables.
All previous twelve error-handling integrations were preserved.

The failure was triggered through the separate controlled-error
test workflow, not AGT-07 itself.

### Export Verification

- Ten connected workflow nodes validated.
- PostgreSQL and Groq credential references verified.
- Error workflow reference persisted and verified.
- Profile and fixture UUIDs replaced with portable placeholders.
- Known secret pattern and live UUID scans passed.
- JSON readback passed for AGT-07 and SYS-01.
- Temporary test workflows excluded.

### Restrictions and Testing Limitations

- No actual YouTube Analytics data was collected.
- Synthetic recommendations cannot establish real audience behavior.
- No growth experiment was performed.
- Reports remain unverified test drafts requiring human review.
- Authorized live analytics ingestion and ANA-01 through ANA-04 remain pending.
- A clean full-workflow regression and AGT-07-specific failure test remain outstanding.
- All production analytics, growth, dispatch and publication authorization flags remain false.

## Phase 3 Implementation Status

AGT-01 Supervisor Agent is implemented and tested for draft task planning.
AGT-02 Research Agent is implemented and tested for manual research analysis.
AGT-03 Scriptwriter Agent is implemented and tested with a human research approval gate.
AGT-04 Fact-checking Agent supports revision-aware supplied-evidence assessment of original V1 and revised V2/V3 scripts.
AGT-05 Creative Agent is implemented and tested for manual Shorts creative planning. AGT-06 is implemented and tested for manual SEO metadata preparation. AGT-07 is partially implemented and synthetic-tested. Live analytics and automatic orchestration remain planned.
SCR-04 Script Revision supports targeted V1-to-V2 and human-directed V2-to-V3 draft revision.
V3 supplied-evidence human fact-check approval is recorded.
APR-02 Script Approval and AGT-05 creative planning are implemented and tested for the recorded V3 draft. Independent source verification, V4+ revision cycles, media generation and automatic dispatch remain pending.
Phase 2 API data retention and production compliance work remain pending.

## SCR-01 | Script Generation

**Status:** Implemented and Tested

**Workflow ID:** `mF8lLImSDDWnHldz`

**Export:** `workflows/scripts/SCR-01-script-generation.json`

**Execution mode:** Manual synchronous sub-workflow orchestration

### Nodes

1. When clicking Execute workflow
2. Set Script Generation Config
3. Execute Scriptwriter Agent
4. Verify Script Generation Completion

### AGT-03 Integration

AGT-03 now contains twelve nodes. Its original ten-node
manual execution branch is preserved.

The additional sub-workflow branch contains:

1. Receive Script Generation Request
2. Validate Script Generation Input

The validated input enters the existing Create Scriptwriter
Agent Run node.

SCR-01 passes the channel profile, approved research review,
provider, model and target duration to AGT-03 and waits for
the child workflow to complete.

Existing research approval, evidence integrity, database
persistence and completion guards remain in place.

### Deterministic Claim Construction

Earlier child executions 315, 318 and 321 failed because
generated claim text did not exactly match segment text.

These failures were recorded through SYS-01 without saving
invalid script drafts.

The structured model response now uses narration_units and
on_screen_units with factual classification and source references.

AGT-03 deterministically reconstructs narration, on-screen
text and exact source-linked claim records.

Existing exact-text validation is preserved.

The persisted scriptwriter_v1 payload contract is unchanged.

### Successful Execution Evidence

| Field | Initial successful child execution | Full SCR-01 regression |
|---|---|---|
| Execution reference | Child 324 | Parent 326 |
| Scriptwriter run ID | 58a10644-be4b-4303-bee2-d7b9da2ad8f5 | d67dc472-5dba-4e31-baf3-d9729c7bb6eb |
| Script ID | 87cdfc79-e552-4f04-983b-756cf7552970 | 1e92e0f0-7e06-47b6-b05e-96198bd8bec5 |
| Script version | 1 | 1 |
| Verified segments | 4 | 4 |
| Verified claims | 3 | 8 |
| Estimated duration | 45 seconds | 45 seconds |
| Narration words | 121 | 95 |
| Estimated WPM | 161 | 127 |
| Total tokens | 2190 | 2258 |
| Run status | completed | completed |
| Verification status | passed | passed |

Database verification confirmed exact claim-text membership
and channel profile linkage for child execution 324.

### Database and Error Handling

- Reuses database migration 012 and existing scriptwriter tables.
- No additional database migration is required.
- No separate SCR-01 application run table is introduced.
- AGT-03 and SCR-01 reference the existing SYS-01 error handler.
- Existing thirteen-table error handling remains unchanged.

### Approval Restrictions

- Structural validation is still required.
- Fact-check approval remains false.
- Human script approval remains false.
- Creative planning authorization remains false.
- Automatic dispatch authorization remains false.
- Publication authorization remains false.

Previously approved script versions remain separate from
newly generated V1 drafts.

### Export Verification

- AGT-03 twelve-node inventory verified.
- SCR-01 four-node inventory verified.
- Original AGT-03 connections preserved.
- Sub-workflow inputs and synchronous invocation verified.
- Portable configuration and secret scans passed.
- Both workflow JSON exports passed readback.
- Both workflows remain inactive for manual execution.
- Temporary test workflows remain excluded.

### Testing Limitations

- Structural validation does not establish factual correctness.
- Complete factual-unit classification is not guaranteed.
- Estimated narration duration is not measured audio duration.
- The regression narration was shorter than the requested word range.
- A fresh direct-manual AGT-03 regression remains outstanding.
- Long-form execution and automatic supervisor dispatch remain untested.
- SCR-02 structural validation and SCR-03 fact-checking orchestration are implemented and tested separately.

## SCR-02 | Script Validation

**Status:** Implemented and Tested

**Workflow ID:** `q0zt9yWg8rs9jfc9`

**Export:** `workflows/scripts/SCR-02-script-validation.json`

**Validation version:** `script_validation_v1`

**Execution mode:** Read-only manual or synchronous sub-workflow validation

### Nodes

1. When clicking Execute workflow
2. Set Script Validation Config
3. Validate Script Validation Input
4. Load Script Validation Context
5. Validate Stored Script

Reusable input branch:

- Receive Script Validation Request
- Validate Script Validation Input (shared execution path)

Total workflow nodes: 6.

### Implementation

- Supports explicit original V1 and revised V2/V3 selection.
- Rejects mismatched script identifiers and version selectors.
- Verifies completed upstream runs and approved research snapshots.
- Verifies selected script lineage and revision parent snapshots.
- Validates V3 human review linkage.
- Preserves immutable research and script context.
- Reconciles source evidence with original research and assigned sources.
- Checks segment identifiers, sequence, roles and duration.
- Checks registered claim ownership and exact-text membership.
- Allows controlled normalization only for documented revision audit entries.
- Recalculates narration word counts and estimated speaking speed.
- Records segment-level pacing warnings.
- Does not modify script payloads, review records or approval decisions.

### Successful Execution Evidence

| Metric | New V1 | Revised V2 | Human-directed V3 |
|---|---:|---:|---:|
| Verified segments | 4 | 4 | 4 |
| Verified claims | 8 | 3 | 3 |
| Verified sources | 3 | 3 | 3 |
| Duration seconds | 45 | 45 | 45 |
| Narration words | 95 | 113 | 101 |
| Estimated WPM | 127 | 151 | 135 |
| Pacing warnings | 4 | 2 | 3 |
| Normalized claims | 0 | 0 | 0 |
| Verification status | Passed | Passed | Passed |

Original V1 script ID:

`1e92e0f0-7e06-47b6-b05e-96198bd8bec5`

Revised V2 script ID:

`63e90777-4316-453d-beb4-22fd4893ca3b`

Human-directed V3 script ID:

`f06bbc37-fd21-4e61-bcba-9605fb894ca7`

Overall narration pace is validated against the existing
90-200 WPM development limits.

Individual segments outside the preferred 135-155 WPM
range produce advisory warnings rather than automatic failures.

### Negative Validation Evidence

A V3 revision UUID was deliberately paired with version number 2.

The context query rejected the mismatched selection, and
Validate Stored Script raised:

Script validation context not found

No application database records were modified.

The standalone JavaScript validator was additionally tested
against the actual V1 context using six in-memory invalid variants:

- Unmatched claim text.
- Invalid segment timing.
- Unknown source reference.
- Invalid claim ownership.
- Modified source evidence.
- Unauthorized publication flag.

All six invalid variants were rejected.

The V1 configuration was restored and a full regression passed.

### Configuration Corrections

The missing error workflow reference was configured and verified.

An extra leading equals sign in the saved query parameter
expression was corrected. A fresh V1 execution passed after
the correction.

The final export audit passed for the corrected configuration.

### Database and Error Handling

- Reuses existing scriptwriter and revision database objects.
- Uses parameterized SELECT-only database access.
- No additional application run or validation-report table.
- No additional database migration.
- Validation results are returned through n8n execution output.
- SYS-01 error workflow reference is configured and verified.
- Existing thirteen-table Central Error Handler remains unchanged.

### Authorization Boundary

Structural validation does not establish factual correctness,
complete factual claim coverage or independent source verification.

SCR-02 grants no human fact-check approval, editorial approval,
creative planning authorization or publication permission.

Existing human approval decisions remain separate and unchanged.

Automatic downstream dispatch remains blocked.

### Testing Limitations

- Actual voiceover timing remains unverified.
- Long-form live execution remains untested.
- Live normalization-fallback coverage remains untested.
- Full reconciliation of linked fact-check report history remains
  the responsibility of the existing evidence-assessment workflow.
- A new SCR-02-specific Central Error Handler execution test
  has not been performed.
- Temporary test workflows remain unpublished and excluded.
- SCR-03 consumes the structural validation result and exact stored-script fingerprint through synchronous sub-workflow invocation.

## SCR-03 | Fact-checking

**Status:** Implemented and Tested

**Workflow ID:** `XnamkL8dFE2qwDP7`

**Export:** `workflows/scripts/SCR-03-fact-checking.json`

**Execution mode:** Manual validated sub-workflow orchestration

### Nodes

1. When clicking Execute workflow
2. Set Fact-checking Config
3. Execute Script Validation
4. Validate Fact-checking Context
5. Execute Fact-checking Agent
6. Verify Fact-checking Completion

### Integration

- Invokes SCR-02 synchronously before AGT-04.
- Requires explicit script identity, version and successful structural validation.
- Computes the SHA-256 fingerprint from the stored PostgreSQL JSONB
  script representation using UTF-8 encoding.
- Passes the validated fingerprint and validation execution identifier
  into AGT-04.
- Checks the selected script version and fingerprint before creating
  an AGT-04 run.
- Reconciles the completed assessment fingerprint with the
  structurally validated script fingerprint.
- Preserves the existing AGT-04 manual execution branch.
- Preserves existing research approval, revision lineage, claim
  verification and database persistence guards.
- Reuses the existing fact-check run and report tables.
- Introduces no application database migration or separate SCR-03 run table.
- Returns the parent, validation and fact-check execution identifiers
  in the orchestration output.

### Successful Execution Evidence

| Metric | Original V1 | Revised V2 |
|---|---|---|
| SCR-03 parent execution | 356 | 364 |
| SCR-02 validation execution | 351 | 365 |
| AGT-04 assessment execution | 355 | 366 |
| Verified segments | 4 | 4 |
| Registered claims | 8 | 3 |
| Unregistered claims | 0 | 1 |
| Assessed claims | 8 | 4 |
| Supported claims | 8 | 3 |
| Partially supported claims | 0 | 1 |
| Snapshot integrity | Passed | Passed |
| Claim reconciliation | Passed | Passed |
| Recommendation | ready_for_human_review | revision_required |
| Review status | pending_review | pending_review |
| Publication authorized | false | false |

Database readback confirmed that selected script fingerprints
matched persisted run snapshots.

The original V1 assessment history contained three completed
runs (346, 349 and 355) and one failed run (352).
The failed run had no associated assessment report.

Repeated V1 assessments of the same script snapshot produced
different recommendations. AI assessment remains subject to human review.

### Negative Test Evidence

A deliberately incorrect 64-character SHA-256 fingerprint
was passed to AGT-04.

The workflow stopped with Missing fact-check context identifiers.
Database verification confirmed:

- Total V1 runs: 4, unchanged.
- Completed runs: 3.
- Failed runs: 1.
- Running runs: 0.
- Saved reports: 3, unchanged.
- Unexpected new runs: 0.

The valid fingerprint expression was restored.

The V2 configuration test also identified a case-sensitive
revision field-name mismatch. Correcting the field name allowed
the complete V2 orchestration to pass.

### Configuration and Export Verification

- SCR-02: six nodes, including the reusable validation branch.
- AGT-04: twelve nodes, including the reusable assessment branch.
- SCR-03: six connected orchestration nodes.
- Manual execution paths preserved.
- Typed input contracts and synchronous invocation checked.
- Existing database and JavaScript guards preserved.
- Restored original V1 SCR-03 configuration.
- Boolean structural-validation input corrected from a fixed true
  value to a dynamic expression during the export audit.
- Corrected Boolean mapping verified in the saved workflow export;
  a fresh live regression after this correction remains outstanding.
- SYS-01 Central Error Handler unchanged.
- Existing thirteen-table centralized failure handling preserved.
- All three exports passed portability, secret-pattern and JSON checks.
- All three application workflows remain inactive for manual use.

### Approval and Testing Limitations

SCR-03 grants no human fact-check approval, script approval,
creative planning authorization, automatic dispatch or publication permission.

The recorded V2 human revision decision and V3 human script
approval remained unchanged after database verification.

SHA-256 matching establishes consistency with the selected
stored script representation. It does not establish factual truth,
independent source verification or authenticated approval.

Production limitations include actual audio timing verification,
complete factual-claim detection, long-form assessment and automatic
orchestration. Fresh direct-manual AGT-04 regression and V3
end-to-end SCR-03 orchestration remain outstanding.

## Phase 4 Implementation Status

SCR-01 through SCR-04 are implemented and tested within
the current manual Shorts development scope.

Human decisions remain separate from AI-generated assessments.
Media generation and publication authorization remain pending.

## MED-01 | Storyboard Creation

**Status:** Implemented and Tested

**Workflow ID:** `jgx53u8MW9JxuhVn`

**Export:** `workflows/media/MED-01-storyboard-creation.json`

**Execution mode:** Manual deterministic workflow

**Storyboard version:** `storyboard_v1`

### Purpose

Construct an auditable storyboard draft from the exact
human-approved script version and completed AGT-05 creative plan.

MED-01 preserves approved narration, on-screen text, factual claims,
source evidence, proposed visual requirements and unresolved
review warnings.

No additional LLM invocation or external media API call is required.

### Workflow Nodes

1. When clicking Execute workflow
2. Set Storyboard Config
3. Validate Storyboard Config
4. Create Media Storyboard Run
5. Load Media Storyboard Context
6. Validate Storyboard Manifest
7. Save Media Storyboard
8. Update Storyboard Run Metadata
9. Verify Storyboard Completion

### Database Integration

Migration `021_create_media_storyboard.sql` introduces:

- `media_storyboard_eligible_context`
- `media_storyboard_runs`
- `media_storyboards`
- `validate_media_storyboard_run()`
- `validate_media_storyboard()`

The eligibility view binds the storyboard to the exact approved
script and creative plan snapshots.

Database validation triggers protect immutable snapshots,
storyboard persistence and run completion transitions.

The application role receives SELECT access and restricted
INSERT permissions. Run metadata updates use column-level
permissions; storyboard payload modification is denied.

### Storyboard Construction

- Preserve exact approved script and creative plan lineage.
- Retain all factual claims and source evidence.
- Convert scene timeline boundaries into milliseconds.
- Construct a flat asset requirement manifest.
- Preserve creative review warnings and normalization records.
- Reconcile scene, asset and warning counts.
- Preserve pending asset licensing and visual review status.
- Keep all production authorization flags false.

### Successful Execution Evidence

| Property | Result |
|---|---|
| Initial successful execution | 370 |
| Full nine-node execution | 375 |
| Script version | V3 |
| Content format | Shorts |
| Aspect ratio | 9:16 |
| Estimated duration | 45 seconds |
| Timeline duration | 45000 milliseconds |
| Verified scenes | 4 |
| Verified asset requirements | 12 |
| Preserved review warnings | 8 |
| Context snapshot integrity | Passed |
| Storyboard snapshot integrity | Passed |
| Timeline reconciliation | Passed |
| Review status | pending_review |

### Verified Scene Timeline

| Scene | Segment | Start ms | End ms | Duration ms |
|---|---|---:|---:|---:|
| SCN-01 | SEG-01 | 0 | 12000 | 12000 |
| SCN-02 | SEG-02 | 12000 | 24000 | 12000 |
| SCN-03 | SEG-03 | 24000 | 36000 | 12000 |
| SCN-04 | SEG-04 | 36000 | 45000 | 9000 |

### Asset Requirements

| Asset type | Count |
|---|---:|
| Fictional interface mockup | 1 |
| Original illustration | 4 |
| Original motion graphic | 3 |
| Text overlay | 4 |
| Total | 12 |

All assets remain planned_not_generated.
All licensing records remain pending_verification.

### Negative Approval Gate Test

A mismatched V2 selector was tested against the V3 approval
and creative plan.

The workflow rejected the invalid storyboard run context.
The database retained two completed runs and two storyboards,
with no additional run or unauthorized storyboard created.

The V3 configuration was restored and verified during export.

### Controlled Failure Evidence

| Property | Result |
|---|---|
| Controlled failure execution | 377 |
| Failed stage | Force Controlled Failure |
| Run status | failed |
| Central Error Handler | Successful |
| Error-log execution linkage | Verified |
| Failed run context snapshot | Preserved |
| Storyboard created by failed run | No |
| Successful runs preserved | 2 |
| Failed runs | 1 |
| Remaining running runs | 0 |

The failure was triggered through the separate controlled-error
test workflow, not the normal MED-01 execution path.

At the MED-01 milestone, SYS-01 supported fourteen application run tables.
The previous thirteen-component SQL was preserved, and the new
storyboard failure integration was tested.

### Export Verification

- Nine-node workflow inventory and connections verified.
- Central Error Handler reference verified.
- Parameterized PostgreSQL queries verified.
- No downstream dispatch connection.
- No external HTTP request node.
- Portable profile, approval and creative plan UUID placeholders.
- Known secret pattern and live application UUID scans passed.
- MED-01 and SYS-01 JSON readback passed.
- Temporary testing workflows excluded.
- MED-01 remains inactive for manual execution.

### Restrictions and Testing Limitations

- Storyboards remain unverified drafts requiring human review.
- The eight creative review warnings remain unresolved.
- MED-01 itself does not generate visual assets, narration audio or video.
- Asset licensing and visual accuracy have not been verified.
- Estimated scene timing is not actual measured audio timing.
- Independent source verification remains outstanding.
- Creative planning approval does not authorize media generation.
- Storyboard approval, media generation, rendering, automatic
  dispatch and publication authorization remain false.
- Broader script-version and long-form storyboard testing remain pending.
- A fresh live regression of the previous thirteen error-handling
  integrations has not been performed.
- Separate media review and production authorization are required
  before actual asset generation.

## Phase 5 Implementation Status

MED-01 Storyboard Creation is implemented and tested within the
recorded V3 Shorts draft-planning scope.

MED-02 Image Generation is implemented and tested within the
explicitly authorized four-image draft generation scope.

MED-03 Footage Collection is partially implemented within the
optional candidate metadata collection scope. The no-footage path
is execution-tested; positive search and cache reuse are synthetic-tested.
Live Pixabay search and actual footage retrieval remain pending.

MED-04 through MED-08 remain planned. Final visual approval,
asset licensing verification, production composition, narration,
rendering and publication remain pending.


## MED-02 | Image Generation

**Status:** Implemented and Tested — Authorized Draft Generation

**Workflow ID:** `AOt21ljjVnQ2ytm5`

**Export:** `workflows/media/MED-02-image-generation.json`

**Generation version:** `image_generation_v1`

**Execution mode:** Manual, authorization-gated live draft generation

### Purpose

Generate original static image drafts from explicitly approved
storyboard asset requirements while preserving script lineage,
authorization boundaries, request integrity and review restrictions.

### Workflow Nodes

1. When clicking Execute workflow
2. Set Image Generation Config
3. Validate Image Generation Config
4. Create Image Generation Run
5. Load Authorized Image Requests
6. Validate Image Request Plan
7. Loop Over Image Requests
8. Reserve Image Generation Request
9. Validate New Image Request Reservation
10. Request Draft Image
11. Validate Generated Image Response
12. Save Generated Image Draft
13. Update Image Request Metadata
14. Verify Image Request Completion
15. Validate Completed Image Batch
16. Update Image Generation Run Metadata
17. Verify Image Generation Completion

Requests execute sequentially with batch size one. The final
completion branch reconciles the entire authorized image batch.

### Human Authorization and Provider

- Approval is bound to the exact V3 script and storyboard snapshots.
- Four original illustration requirements were explicitly approved.
- Eight other storyboard asset requirements remain outside this scope.
- All eight storyboard review warnings remain preserved.
- Provider: Cloudflare Workers AI.
- Model: `@cf/black-forest-labs/flux-1-schnell`.
- Billing plan: `workers_free`, human-attested.
- Provider connectivity and model catalog verified.
- Generation request limit: four.
- Requests per asset: one.
- Diffusion steps: four.
- Paid usage, automatic retries and paid fallback are prohibited.
- Rendering, automatic dispatch and publication remain unauthorized.

Billing plan and available quota were confirmed by the operator.
Actual billing and usage were not independently audited.

### Database Integration

Migration `022_create_media_image_scope_approval.sql` introduces:

- `media_image_scope_candidates`
- `media_image_scope_approvals`
- `media_image_scope_approved_context`

Migration `023_create_media_image_generation.sql` introduces:

- `media_image_generation_scope_candidates`
- `media_image_generation_authorizations`
- `media_image_generation_eligible_context`
- `media_image_request_candidates`
- `media_image_generation_runs`
- `media_image_generation_requests`
- `media_generated_images`

Database constraints and validation triggers protect immutable
approval snapshots, authorized prompts, request reservations,
image persistence and completion transitions.

Generated images are stored as bounded PostgreSQL BYTEA values
with byte counts, MIME types, dimensions and SHA-256 fingerprints.

The application role cannot create human authorization records,
modify immutable payloads or delete stored image evidence.
Lifecycle updates use restricted column-level permissions.

### Successful Execution Evidence

| Property | Result |
|---|---|
| Live n8n execution | 390 |
| Execution mode | live_draft |
| Script version | V3 |
| Authorized requests | 4 |
| Completed requests | 4 |
| Verified generated images | 4 |
| Unique image hashes | 4 |
| Image format | JPEG |
| Image dimensions | 1024 x 1024 |
| Total persisted bytes | 1323854 |
| Authorization snapshot integrity | Passed |
| Request and response linkage | Passed |
| Database image hash reconciliation | Passed |
| Batch reconciliation | Passed |
| External Pillow full image decoding | Passed |
| Review status | pending_review |
| Licensing status | pending_verification |
| Publication authorized | false |

### Generated Image Drafts

| Asset ID | Byte count |
|---|---:|
| SCN-01-A01 | 510532 |
| SCN-02-A01 | 335810 |
| SCN-03-A02 | 225356 |
| SCN-04-A03 | 252156 |

All four files were extracted and independently decoded as
1024 x 1024 RGB images. File integrity checks passed.

External decoding evidence does not alter immutable database
draft records or grant visual and licensing approval.

### Preflight and Negative Tests

- Exact workflow inventory and connections verified.
- SQL preparation and JavaScript syntax verification passed.
- Synthetic database integration verified four image records
  and rolled back without external API calls.
- Duplicate request reservation rejected.
- Modified authorized prompt rejected.
- Premature batch completion rejected.
- Valid PNG and JPEG response fixtures accepted.
- Malformed, unsupported and oversized image fixtures rejected.
- Invalid HTTP and provider responses rejected.
- Execution context mismatch rejected.
- Duplicate live-run creation blocked.
- Synthetic test transactions rolled back successfully.

### Central Error Handler Integration

At the MED-02 milestone, SYS-01 supported fifteen application run tables and
additional image-generation request failure tracking.

| Execution | Result |
|---|---|
| 386 | Controlled failure; stale published handler revision detected |
| 388 | Controlled failure; corrected published handler verified |
| 390 | Successful authorized live generation |

The original execution 386 error log was preserved and its
stale running record was reconciled to failed.

Execution 388 verified the corrected active error-handler version.
Request-level failure handling was additionally verified using
a rolled-back synthetic SQL integration test.

Final database reconciliation:

- Failed controlled runs: 2.
- Completed live runs: 1.
- Running runs: 0.
- Completed live requests: 4.
- Generated image drafts: 4.

### Export Verification

- Seventeen-node workflow and connections verified.
- Central Error Handler reference verified.
- Portable profile and generation authorization selectors.
- Cloudflare credential referenced without embedding its token.
- No hardcoded live account ID or generated image bytes.
- Automatic retries disabled.
- MED-02 and SYS-01 JSON readback passed.
- Temporary test workflows excluded.
- MED-02 remains inactive for controlled manual execution.

### Restrictions and Testing Limitations

- Generated images remain unverified drafts.
- Final human visual approval and output licensing verification
  remain outstanding.
- Square images require later 9:16 video composition.
- Actual narration timing and mobile readability remain unverified.
- The model weight license does not establish output-specific rights.
- Direct node execution or manual replay may bypass normal
  reservation sequencing; trusted-editor controls remain necessary.
- Database reservations do not independently prove provider-side
  request counts or billing.
- Production concurrency, artifact retention and broader regression
  testing remain pending.
- No narration, rendering, automatic dispatch or publication
  was authorized or performed by MED-02.

## MED-03 | Footage Collection

**Status:** Partially Implemented — Live Search Pending

**Workflow ID:** `3z15at08u2ulJ8Cg`

**Export:** `workflows/media/MED-03-footage-collection.json`

**Collection version:** `footage_collection_v1`

**Execution mode:** Manual, conditional and authorization-gated

### Purpose

Determine whether an immutable storyboard requires stock footage
and conditionally collect authorized candidate metadata.

A storyboard without stock footage requirements completes with
the `not_required` outcome, without creating a search request,
calling an external provider or downloading footage.

### Workflow Nodes

1. When clicking Execute workflow
2. Set Footage Collection Config
3. Validate Footage Collection Config
4. Create Footage Collection Run
5. Validate Footage Collection Run
6. Footage Search Required
7. Reserve Footage Search Request
8. Validate Footage Search Reservation
9. External Footage Search Required
10. Request Pixabay Video Search
11. Reject Pixabay Search Error
12. Validate Pixabay Video Response
13. Save Footage Response Cache
14. Load Cached Footage Response
15. Complete Footage Search Request
16. Verify Footage Search Completion
17. Update Footage Collection Run
18. Load Footage Collection Verification
19. Verify Footage Collection Completion

### Conditional Execution and Search Policy

- Only storyboard assets classified as `stock_footage_candidate`
  are eligible for the positive search path.
- Human authorization must bind the selected asset, storyboard
  context and approved search query.
- A collection run without footage requirements uses the
  `not_required` mode.
- Authorized positive searches use either `external_api` or
  `cache_hit` request mode.
- Provider configured: Pixabay Free API.
- Endpoint: `https://pixabay.com/api/videos/`.
- Search policy: `pixabay_video_search_v1`.
- Result limit: five candidates.
- Search filters: English, film, safe search and popular ordering.
- One external request reservation per authorization.
- Response cache lifetime: 24 hours.
- A fresh matching cache must be reused.
- Recent external request reservations restrict repeated external
  searches, including conservative handling of failed reservations.
- HTTP timeout: 30000 milliseconds.
- HTTP redirects, automatic retries and paid usage are disabled.
- Provider errors are routed through a sanitized failure node.

Provider credentials remain in n8n credential storage.
The live Pixabay credential and response format have not been
verified by an actual external search.

### Database Integration

Migration `024_create_media_footage_collection.sql` introduces
four application tables and five views.

Tables:

- `media_footage_search_authorizations`
- `media_footage_collection_runs`
- `media_footage_search_requests`
- `media_footage_search_cache`

Views:

- `media_footage_eligible_context`
- `media_footage_scope_candidates`
- `media_footage_search_approved_context`
- `media_footage_fresh_cache`
- `media_footage_candidates`

Database constraints and validation triggers enforce snapshot
integrity, authorization scope, immutable request payloads,
cache linkage, candidate metadata validation and terminal
status transitions.

The application role can read eligible context, create
permitted runs, reserve requests and insert validated responses.
Human authorization records are not writable by the
application role. Lifecycle updates are restricted to
authorized columns.

Candidate metadata remains subject to human review and
licensing verification. A provider URL is not evidence
of permission to download, use or publish an asset.

### Successful Execution Evidence

| Property | Result |
|---|---|
| n8n execution | 394 |
| Script version | V3 |
| Collection mode | not_required |
| Collection outcome | not_required |
| Workflow verification | Passed |
| Final run status | completed |
| Storyboard scenes | 4 |
| Asset requirements | 12 |
| Preserved review warnings | 8 |
| Stock footage requirements | 0 |
| Search requests | 0 |
| External search requests | 0 |
| Cache records | 0 |
| Candidate metadata records | 0 |
| Downloaded footage files | 0 |
| Context snapshot integrity | Passed |
| Count reconciliation | Passed |
| Publication authorized | false |

Execution 394 followed the False branch of
`Footage Search Required`, bypassing all search and cache
processing nodes and completing through the final
database verification branch.

### Synthetic Positive and Negative Testing

- Migration structure, rollback dry-run and role permissions verified.
- All nineteen workflow nodes and connections verified.
- Seven PostgreSQL queries and seven JavaScript code nodes audited.
- Zero-footage database integration passed.
- Valid synthetic Pixabay response and zero-result fixtures accepted.
- Invalid HTTP status, counts, URLs, duplicate candidates,
  duration, dimensions and execution context rejected.
- A rollback-only stock footage fixture was created using
  existing creative and storyboard validation guards.
- Synthetic external-response persistence and cache-hit
  integration produced two completed search requests.
- Both synthetic requests referenced one shared cache record.
- One candidate per synthetic run was reconciled.
- Fresh-cache external request attempts rejected.
- Modified request payloads rejected.
- Premature collection completion rejected.
- Terminal run transitions rejected.
- Application cache modification rejected.
- Malformed cached responses rejected.
- All synthetic transactions rolled back with no residual records.
- The original V3 storyboard remained unchanged.

These tests did not contact Pixabay or download footage.

### Central Error Handler Integration

At MED-03 completion, SYS-01 supported sixteen application run tables and
two request tables: image generation and footage search.

| Execution | Result |
|---|---|
| 392 | Actual controlled failure; footage collection run marked failed |
| 394 | Successful manual no-footage collection |

Request-level failure handling was additionally verified using
the actual saved SYS-01 SQL in a rollback-only integration test.

Final database reconciliation:

- Failed controlled runs: 1.
- Completed no-footage runs: 1.
- Running runs: 0.
- Persistent search authorizations: 0.
- Persistent search requests: 0.
- Cache records: 0.
- Footage candidates: 0.
- Unauthorized publication records: 0.

### Export Verification

- Workflow configuration and connections preserved.
- Nineteen-node workflow JSON readback passed.
- Profile and storyboard selectors replaced with portable placeholders.
- Default search authorization selector is `none`.
- Pixabay credential reference exported without its secret.
- Known live UUID and secret-pattern scans passed.
- Temporary test workflows excluded.
- MED-03 remains inactive for controlled manual execution.
- Only SYS-01 Central Error Handler remains active.

### Restrictions and Testing Limitations

- Actual Pixabay API search remains untested.
- Live provider credential validity, response compatibility and
  provider-side usage are not independently verified.
- Positive search and cache-hit database paths were
  synthetic-tested, not verified through a live n8n provider run.
- Full cache-expiry, concurrency and broad regression
  testing remain pending.
- Direct node execution and trusted-editor changes can bypass
  normal sequencing; controlled full-workflow execution is required.
- Raw HTTP error execution history may contain sensitive
  request details despite sanitized central error messages.
- No actual stock footage file was selected or downloaded.
- Human review and asset licensing verification remain required.
- Paid usage, automatic retries, rendering, automatic
  dispatch and publication remain unauthorized.

## MED-04 | Voice Generation

**Status:** Implemented and Tested — narration audio drafts only.

**Export:** `workflows/media/MED-04-voice-generation.json`

**Execution mode:** Controlled manual execution.

### Purpose

Generate authorized narration audio from the exact approved
script and storyboard snapshots using a local CPU-based
Kokoro TTS worker. Generation does not constitute audio
quality approval, licensing approval or rendering authorization.

### Node Inventory

1. Manual Trigger
2. Set Voice Generation Config
3. Validate Voice Generation Config
4. Create Voice Generation Run
5. Load Authorized Narration Requests
6. Validate Narration Request Plan
7. Loop Over Narration Requests
8. Reserve Narration Generation Request
9. Validate Narration Request Reservation
10. Request Draft Narration
11. Reject TTS Worker Error
12. Validate Generated Narration Audio Response
13. Save Generated Narration Audio Draft
14. Update Narration Request Metadata
15. Verify Narration Request Completion
16. Validate Completed Narration Batch
17. Update Voice Generation Run Metadata
18. Verify Voice Generation Completion

The workflow contains eighteen nodes, including six PostgreSQL
nodes, eight Code nodes and one local HTTP request node.

### Local Worker Configuration

- Provider: `local_kokoro`.
- Model: `kokoro-82m-v1.0-onnx-int8`.
- Runtime: Kokoro ONNX 0.6.1, CPUExecutionProvider.
- Voice: `af_heart`.
- Language: `en-us`.
- Speed: 1.0.
- Output: mono WAV, PCM signed 16-bit, 24000 Hz.
- Deployment: `compose.tts.yaml` and `media_worker/tts/`.
- Internal HTTP endpoint: `http://tts-worker:8000/v1/narration`.
- Health endpoint: `/health`.
- Sequential batch size: one request.
- HTTP timeout: 240000 milliseconds.
- Authentication: dedicated Bearer Auth credential.
- Automatic retries and paid fallback are not enabled.

The worker accepts a reserved request identifier and the
corresponding n8n execution identifier, rather than arbitrary
narration text. A restricted database role performs a one-time
request claim and retrieves the approved narration.

The worker uses a non-root container, read-only model mount,
read-only root filesystem, dropped capabilities and no
host-published port. A bounded executable temporary filesystem
supports phonemizer shared-library loading.

### Database Integration

Migration `025_create_media_voice_generation.sql` introduces
four tables, three views, six validation or supporting functions
and four validation triggers.

Tables:

- `media_voice_generation_authorizations`
- `media_voice_generation_runs`
- `media_voice_generation_requests`
- `media_generated_voice_audio`

Views:

- `media_voice_eligible_context`
- `media_voice_generation_eligible_context`
- `media_voice_request_candidates`

The migration enforces exact narration snapshots, human
authorization, one live run per authorization, sequential
request reservation, one-time worker claims, immutable audio
records, SHA-256 integrity and bounded PCM WAV metadata.

The application role cannot create human authorizations or
claim worker requests. The dedicated `youtube_tts_worker` role
can execute the restricted request-claim function without direct
application table access.

### Successful Live Execution Evidence

| Property | Result |
|---|---|
| n8n execution ID | 399 |
| Script version | V3 |
| Final run status | completed |
| Workflow verification | Passed |
| authorized requests | 4 |
| Completed requests | 4 |
| Generated WAV drafts | 4 |
| Verified narration segments | 4 |
| Estimated narration duration | 45000 ms |
| Measured narration duration | 47319 ms |
| Total timing difference | +2319 ms |
| Persisted frames | 1135648 |
| Persisted audio bytes | 2271472 |
| Total worker inference time | 128943 ms |
| Audio SHA-256 verification | Passed |
| Independent full PCM decoding | Passed |
| Publication authorized | false |

#### Per-segment Timing

| Segment | Estimated ms | Actual ms | Difference ms |
|---|---:|---:|---:|
| SEG-01 | 12000 | 8662 | -3338 |
| SEG-02 | 12000 | 10219 | -1781 |
| SEG-03 | 12000 | 17611 | +5611 |
| SEG-04 | 9000 | 10827 | +1827 |
| Total | 45000 | 47319 | +2319 |

The actual duration does not automatically alter the approved
storyboard. Timeline alignment remains a separate media stage.

### Testing Evidence

- Host CPU inference and offline container inference passed.
- Model and voice artifact SHA-256 integrity verified.
- Migration rollback dry-run and role permission tests passed.
- One-time worker claim and duplicate claim rejection passed.
- Unauthorized and modified request guards verified.
- Synthetic WAV persistence, metadata validation and terminal
  lifecycle transitions verified.
- All six saved PostgreSQL queries passed preparation and
  complete rollback-only synthetic integration.
- Eight JavaScript nodes and request expressions audited.
- Synthetic positive and negative audio-response tests passed.
- Narration plan, reservation, request completion, batch
  reconciliation and final verifier tests passed with mocked
  node references.
- Worker health, authentication, unauthorized request rejection
  and running container security verified.
- Live sequential n8n execution generated four WAV audio drafts.
- Independent standard-library WAV and SoundFile PCM decoding
  agreed for all four extracted audio files.
- Generated audio bytes and full model artifacts remain outside
  the Git repository.

### Central Error Handler Integration

SYS-01 now supports seventeen application run tables and three
request tables, for twenty failure update targets.

The MED-04 integration records voice generation run and request
failures using parent-first failure handling. Both the actual
controlled n8n failure and the rollback-only claimed-request
failure integration passed.

Final persistent run reconciliation:

- Failed controlled runs: 1.
- Completed live runs: 1.
- Running runs: 0.
- Completed narration requests: 4.
- Generated audio drafts: 4.
- Original human generation authorization retained.
- No automatic retry or unauthorized publication.

### Human Listening Observation & Limitations

The human reviewer listened to all four audio drafts and
reported a slight, intermittent, microphone-like ping sound.
The source of this perceived artifact has not been established,
and audio quality approval has not been granted.

Signal-level diagnostics were performed without changing the
original files. Further listening, transient-noise investigation
and potentially non-destructive audio cleanup remain required.

Additional limitations:

- Actual narration duration exceeds the storyboard estimate by
  2319 milliseconds; scene-level alignment remains pending.
- Naturalness, pronunciation and pacing require human review.
- Audio and voice asset licensing remains pending verification.
- No general speech-transcription or semantic audio comparison
  has been performed.
- Full concurrency, interruption recovery, adversarial testing
  and broad cross-workflow regression testing remain pending.
- The local HTTP interface is for the trusted Docker development
  network; it is not a public production API.
- The worker has no host-published port, but network egress is
  not independently restricted by the normal Compose deployment.
- Raw n8n HTTP execution history can contain audio Base64 and
  request metadata; execution retention and access must be managed.
- A worker failure after a claim requires explicit human
  intervention instead of an automatic retry.
- Voice cloning, paid usage, rendering, automatic dispatch and
  publication remain unauthorized.

### Export Verification

- Eighteen-node workflow configuration and connections preserved.
- Live profile and generation authorization selectors replaced
  with portable placeholders.
- Model fingerprints and credential references preserved.
- Actual secret value and known live UUID scans passed.
- Temporary controlled-test workflows excluded.
- MED-04 remains inactive for controlled manual execution.
- Only SYS-01 Central Error Handler remains active.
- The local TTS worker was stopped following testing.

## Application Database Migrations

| Migration | Purpose |
|---|---|
| `001_create_channel_profiles.sql` | Channel profile configuration |
| `002_create_keyword_research.sql` | Research runs and video evidence |
| `003_add_research_run_status.sql` | Run status and completion metadata |
| `004_add_execution_tracking.sql` | n8n execution and failure tracking |
| `005_create_workflow_error_logs.sql` | Shared workflow error records |
| `006_create_trend_discovery.sql` | Trend discovery runs, video snapshots and topic signals |
| `007_create_competitor_analysis.sql` | Competitor registry, analysis runs and channel/video snapshots |
| `008_create_topic_scoring.sql` | Editorial topic candidates, scoring runs and ranked score snapshots |
| `009_create_research_briefs.sql` | Topic research sources, brief runs and structured research briefs |
| `010_create_supervisor_agent.sql` | Supervisor agent runs and validated draft task plans |
| `011_create_research_agent.sql` | Research agent runs and structured research reports |
| `012_create_scriptwriter_agent.sql` | Human research reviews, scriptwriter runs and draft scripts |
| `013_create_fact_check_agent.sql` | Fact-check runs, script snapshots and evidence assessment reports |
| `014_create_script_revision.sql` | Revision runs, linked fact-check snapshots, versioned scripts and revision references |
| `015_create_script_fact_check_reviews.sql` | Human decisions, reviewed script snapshots, linked report snapshots and deferred validation |
| `016_add_human_review_revision_linkage.sql` | Parent revision and human review references for subsequent script revisions |
| `017_create_script_approval.sql` | Version-specific human editorial decisions, approval candidates and creative planning authorization |
| `018_create_creative_agent.sql` | Approval-gated creative runs, storyboard plans and snapshot validation triggers |
| `019_create_seo_agent.sql` | SEO eligibility context, execution tracking, metadata drafts and snapshot validation triggers |
| `020_create_analytics_agent.sql` | Synthetic input snapshots, deterministic metric calculation, analytics runs and test-only reports |
| `021_create_media_storyboard.sql` | Approval-gated storyboard context, deterministic draft manifests, run tracking and persistence validation |
| `022_create_media_image_scope_approval.sql` | Human approval of exact static image draft requirements and preserved warning snapshots |
| `023_create_media_image_generation.sql` | Provider authorization, request reservations, generated image storage and lifecycle validation |
| `024_create_media_footage_collection.sql` | Optional footage eligibility, human search authorization, request reservations, response caching and candidate metadata validation |
| `025_create_media_voice_generation.sql` | Approved narration authorization, one-time worker claims, WAV audio storage, fingerprint validation and lifecycle tracking |
