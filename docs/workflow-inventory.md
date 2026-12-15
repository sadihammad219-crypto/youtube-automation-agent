# Workflow Inventory

**Project:** YouTube Automation Agent
**Current Stage:** Phase 2 - Niche & Trend Research
**Last Updated:** 2026-12-15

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
| Blocked | Workflow cannot proceed because of an unresolved dependency |

A workflow must not be marked Tested without execution evidence.

## 4. System Workflows

| ID | Workflow Name | Responsibility | Status |
|---|---|---|---|
| SYS-00 | Platform Smoke Test | Verify manual execution and structured output | Tested |
| SYS-01 | Central Error Handler | Process workflow errors and record failure details | Planned |
| SYS-02 | Execution Monitoring | Monitor execution status and operational health | Planned |
| SYS-03 | Job State Management | Track content production job status | Planned |

## 5. Research Workflows

| ID | Workflow Name | Responsibility | Status |
|---|---|---|---|
| RES-01 | Channel Configuration | Collect channel configuration and save profiles in PostgreSQL | Implemented and Tested |
| RES-02 | Keyword Research | Collect and normalize keyword information | Planned |
| RES-03 | Trend Discovery | Discover relevant trending topics | Planned |
| RES-04 | Competitor Analysis | Analyze relevant public competitor content | Planned |
| RES-05 | Topic Scoring | Evaluate and rank candidate topics | Planned |
| RES-06 | Research Brief | Prepare structured research findings with source references | Planned |

## 6. AI Agent Workflows

| ID | Workflow Name | Responsibility | Status |
|---|---|---|---|
| AGT-01 | Supervisor Agent | Coordinate specialist agents and workflow decisions | Planned |
| AGT-02 | Research Agent | Analyze research findings and content opportunities | Planned |
| AGT-03 | Scriptwriter Agent | Develop original video scripts | Planned |
| AGT-04 | Fact-checking Agent | Identify unsupported claims and verify references | Planned |
| AGT-05 | Creative Agent | Develop visual concepts and storyboards | Planned |
| AGT-06 | SEO Agent | Prepare metadata and optimization recommendations | Planned |
| AGT-07 | Analytics Agent | Analyze channel performance and recommend improvements | Planned |

## 7. Script Workflows

| ID | Workflow Name | Responsibility | Status |
|---|---|---|---|
| SCR-01 | Script Generation | Generate structured video scripts | Planned |
| SCR-02 | Script Validation | Validate script structure and required fields | Planned |
| SCR-03 | Fact-checking | Review claims and record supporting sources | Planned |
| SCR-04 | Script Revision | Apply approved editorial feedback | Planned |

## 8. Media Workflows

| ID | Workflow Name | Responsibility | Status |
|---|---|---|---|
| MED-01 | Storyboard Creation | Convert approved scripts into scenes | Planned |
| MED-02 | Image Generation | Generate supporting visual assets | Planned |
| MED-03 | Footage Collection | Retrieve suitable licensed footage | Planned |
| MED-04 | Voice Generation | Produce narration audio | Planned |
| MED-05 | Subtitle Preparation | Prepare synchronized subtitles | Planned |
| MED-06 | Video Rendering | Submit jobs to the rendering worker | Planned |
| MED-07 | Render Monitoring | Track rendering progress and output | Planned |
| MED-08 | Asset Management | Track media references and licensing metadata | Planned |

## 9. Approval Workflows

| ID | Workflow Name | Responsibility | Status |
|---|---|---|---|
| APR-01 | Topic Approval | Obtain human approval for selected topics | Planned |
| APR-02 | Script Approval | Obtain script review and approval | Planned |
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

Two workflows have been exported from the local n8n instance:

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

The latest n8n export contained two workflows.

## 17. Future Maintenance

Update this inventory whenever a workflow is created, modified,
tested, deprecated or removed.

Keep workflow status aligned with actual implementation evidence.

Current stage: Phase 2 - Niche & Trend Research.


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
