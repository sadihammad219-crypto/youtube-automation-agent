# Setup and Development Guide

**Project:** YouTube Automation Agent
**Current Stage:** Phase 5 - Media Workflow Development
**Last Updated:** 2026-12-23

## 1. Overview

This guide explains how to configure, start, verify and maintain
the local YouTube Automation Agent development environment.

The initial infrastructure consists of n8n and PostgreSQL
running through Docker Compose.

## 2. Prerequisites

Required software:

- Windows with WSL2 Ubuntu, or native Linux.
- Docker Desktop with WSL2 engine when using Windows.
- Docker integration enabled for Ubuntu.
- Docker CLI.
- Docker Compose.
- A modern web browser.
- Git for version control.

## 3. Project Directory

Recommended WSL project location:

/home/hammad/projects/youtube-automation-agent

Open Ubuntu and navigate to the project directory:

    cd ~/projects/youtube-automation-agent

Verify the location:

    pwd

Use the Linux filesystem for active development instead of
Windows-mounted directories.

## 4. Docker Environment Verification

Verify Docker availability:

    docker --version
    docker compose version
    docker info

Docker Engine must be accessible before starting the project.

If Docker is unavailable in WSL:

1. Open Docker Desktop.
2. Verify that the WSL 2 based engine is enabled.
3. Verify Ubuntu integration.
4. Restart Docker Desktop if necessary.
5. Reopen Ubuntu and test Docker again.

## 5. Environment Configuration

The project uses two environment files:

- `.env.example`: safe template containing placeholders.
- `.env`: private runtime configuration containing secrets.

For a fresh installation, create the private environment file:

    cp .env.example .env

Generate separate random values using:

    openssl rand -hex 32

Use one generated value for the PostgreSQL password and another
for the n8n encryption key.

Restrict file permissions:

    chmod 600 .env

Important:
- Never commit `.env`.
- Never replace an existing encryption key casually.
- Preserve existing database credentials when restarting.
- Back up the encryption key securely.

For an existing installation, preserve the current `.env`.

## 6. Docker Compose Configuration

The project defines two services:

### PostgreSQL

- Image: postgres:17-alpine
- Database: youtube_automation
- Internal port: 5432
- Persistent volume: postgres_data
- Health check: pg_isready

### n8n

- Image: n8nio/n8n:3.5.6
- Editor port: 5678
- Local address: 127.0.0.1:5678
- Persistent volume: n8n_data
- Database: PostgreSQL

The PostgreSQL service must become healthy before n8n starts.

PostgreSQL is not directly published to the host.

## 7. Validate and Start Services

Navigate to the project directory:

    cd ~/projects/youtube-automation-agent

Validate the Compose configuration:

    docker compose config --quiet

Pull the required images:

    docker compose pull

Start the containers:

    docker compose up -d

Inspect their status:

    docker compose ps

Expected services:

- postgres
- n8n

PostgreSQL should report healthy.

## 8. Access n8n

Open the following address in your browser:

http://localhost:5678

On the first launch:

1. Create the n8n owner account.
2. Complete the initial setup.
3. Skip optional AI model onboarding if no provider has been selected.
4. Open the workflow editor.

The local instance currently uses HTTP and is not intended
for public internet exposure.

## 9. Verify Database Connectivity

Check PostgreSQL readiness:

    docker compose exec -T postgres sh -c 'pg_isready -U "$POSTGRES_USER" -d "$POSTGRES_DB"'

Inspect n8n container status:

    docker compose ps

Inspect the database tables:

    docker compose exec -T postgres sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "\dt public.*"'

The database should contain n8n application tables.

## 10. Verify n8n HTTP Availability

Run:

    curl -sS -o /dev/null -w 'HTTP Status: %{http_code}\n' http://localhost:5678/

An HTTP 200 response indicates that the editor endpoint is
responding successfully.

For startup diagnostics:

    docker compose logs --tail=50 n8n

## 11. Workflow Development

The project stores workflow exports in the following directories:

- workflows/research/
- workflows/agents/
- workflows/script/
- workflows/media/
- workflows/publishing/
- workflows/analytics/
- workflows/shared/

Workflow development rules:

1. Use stable workflow identifiers.
2. Keep workflows modular and reusable.
3. Validate inputs and outputs.
4. Add error handling and retry policies.
5. Test successful and failure paths.
6. Export important tested workflows.
7. Review exported files before committing.
8. Never include API secrets in workflow exports.

## 12. Stop and Restart Services

Stop containers while preserving their persistent data:

    docker compose down

Start them again:

    docker compose up -d

Restart services without removing volumes:

    docker compose restart

Do not routinely use:

    docker compose down -v

That command removes named volumes and can permanently delete
the stored n8n and PostgreSQL data.

## 13. Troubleshooting

### Docker command not found

Check Docker Desktop and WSL integration.

Then reopen Ubuntu and verify:

    docker info

### PostgreSQL is unhealthy

Inspect logs:

    docker compose logs --tail=100 postgres

Verify environment configuration and database readiness.

### n8n is unavailable

Inspect logs:

    docker compose logs --tail=100 n8n

Check service status:

    docker compose ps

### Compose validation fails

Run:

    docker compose config

Check YAML indentation, environment variable names and `.env`.

### Python task runner warning

The current n8n logs report that Python is unavailable in
the internal task-runner environment.

Python Code node execution must not be assumed to work.

An external task runner or independent Python service must
be configured and tested before Python-dependent processing.

## 14. Persistent Data and Backup

Docker named volumes preserve application data across
ordinary container restarts and recreation.

Important data includes:

- PostgreSQL database files.
- n8n workflow and configuration data.
- Encrypted credential data.

The following must be backed up securely:

- PostgreSQL data.
- n8n encryption key.
- Environment configuration.
- Workflow exports.
- Application data.
- Media metadata and references.

Backup restoration must be tested before production use.

## 15. Deployment Considerations

The current configuration is for local development.

Before public deployment:

- Configure HTTPS and secure cookies.
- Review reverse-proxy settings.
- Protect administrative access.
- Configure production secret management.
- Implement database backup and recovery.
- Configure task runners appropriately.
- Establish monitoring and alerting.
- Review YouTube API permissions and quotas.
- Test human approval and duplicate-prevention controls.

## 16. Current Environment Status

Verified components:

- WSL2 Ubuntu development environment.
- Docker Engine connectivity.
- Docker Compose configuration.
- n8n 3.5.6.
- PostgreSQL 17.
- Persistent Docker volumes.
- n8n owner account.
- Workflow execution.
- PostgreSQL workflow persistence.

The application database `youtube_agent_app` is separate from
the n8n internal database. Application migrations 001–025 create
channel profiles, keyword research runs and video evidence, trend
discovery runs, video snapshots, legacy topic signals, lifecycle tracking,
shared workflow error logs, competitor registry, analysis runs,
competitor channel/video snapshots, editorial topic candidates, scoring runs,
ranked score snapshots, research sources, brief runs, structured briefs,
supervisor agent runs, validated task plans, research agent runs
and structured research reports, human research-report reviews,
scriptwriter agent runs, structured draft scripts, fact-check
agent runs, evidence assessment reports, revision runs,
linked assessment snapshots, versioned script drafts, human fact-check reviews, script approval records, creative agent runs, structured creative plans, SEO runs, metadata drafts, synthetic analytics input snapshots, analytics runs, test-only reports, storyboard runs, deterministic storyboard drafts, image scope approvals, generation authorizations, generation runs, request reservations, generated image records, footage search authorizations, collection runs, search requests and response-cache records, voice generation authorizations, narration requests, one-time worker claims and generated WAV audio records.

RES-01, RES-02, RES-03, RES-04, RES-05, RES-06, AGT-01, AGT-02, AGT-03, AGT-04, AGT-05, AGT-06, SCR-01, SCR-02, SCR-03, SCR-04, APR-02, MED-01, MED-02, MED-04 and SYS-01 have been implemented and tested.
RES-04, RES-05, RES-06, AGT-01, AGT-02, AGT-03, AGT-04, AGT-05, AGT-06 and SCR-04 successful and controlled failure paths
have been verified through PostgreSQL. AGT-07 is partially implemented and synthetic-tested. MED-03 is partially implemented with verified no-footage execution and synthetic search/cache integration. Live analytics, live footage search, media production,
authenticated review interfaces, remaining human approval gates
and publishing remain under development.

### RES-02 and RES-03 Profile Configuration

1. Create a channel profile using RES-01.
2. Replace REPLACE_WITH_CHANNEL_PROFILE_UUID in the respective Set Config node.
3. Configure the search query, region and relevance language.
4. Bind PostgreSQL and YouTube API credentials and configure SYS-01.
5. Execute and verify profile-linked research records.
6. Keep RES-03 in raw-public-evidence mode.

### RES-04 Configuration

1. Apply migrations 001–007 in order.
2. Grant the application role SELECT, INSERT and UPDATE on the
   four competitor tables.
3. Create a channel profile using RES-01.
4. Register verified competitor channel IDs for that profile.
5. Import RES-04 and bind the PostgreSQL and YouTube API credentials.
6. Replace REPLACE_WITH_CHANNEL_PROFILE_UUID in Set Competitor Config.
7. Select the imported SYS-01 workflow in Error Workflow settings.
8. Execute and verify snapshot counts and final status.

### RES-05 Configuration

1. Apply migrations 001–008 in order.
2. Grant the application role SELECT, INSERT and UPDATE on the three topic scoring tables.
3. Create or select a channel profile using RES-01.
4. Insert independently assessed editorial candidates with ratings from 1–5.
5. Import RES-05 and bind the PostgreSQL credential.
6. Replace REPLACE_WITH_CHANNEL_PROFILE_UUID in Set Scoring Config.
7. Configure max_candidates (default: 20).
8. Select the updated SYS-01 in Error Workflow settings.
9. Execute and verify expected, saved and verified counts.

RES-05 does not require YouTube API access or an LLM provider.

### RES-06 Configuration

1. Apply migrations 001–009 in order.
2. Grant SELECT, INSERT and UPDATE on the three research brief tables to the application role.
3. Complete RES-05 for the selected channel profile.
4. Insert reviewed source evidence for the selected topic, including claims, URLs and limitations.
5. Import RES-06 and bind the PostgreSQL credential.
6. Replace REPLACE_WITH_CHANNEL_PROFILE_UUID in Set Brief Config.
7. Configure rank_position (default: 1) and max_evidence (default: 10).
8. Select the updated SYS-01 workflow in Error Workflow settings.
9. Execute and verify payload persistence, evidence counts and final status.

RES-06 does not require a YouTube API key or an LLM provider. Research briefs retain pending review status and are not publishing approvals.

Current stage: Phase 5 - Media Workflow Development. MED-01 deterministic storyboard creation and MED-02 authorized static image draft generation are implemented and tested. MED-03 conditional footage candidate metadata collection is partially implemented; live provider search remains pending. MED-04 local narration draft generation is implemented and tested. SCR-01 through SCR-04 are implemented and tested within the current manual Shorts scope. AGT-01 draft planning, AGT-02 manual research analysis, AGT-03 approved-research scriptwriting, AGT-04 revision-aware supplied-evidence assessment and SCR-04 targeted script revision are implemented and tested. Production compliance work remains pending.

### AGT-01 Configuration

1. Apply migrations 001–010 in order.
2. Grant SELECT, INSERT and UPDATE on `supervisor_agent_runs` and
   `supervisor_agent_plans` to the application role.
3. Complete RES-06 for the selected channel profile.
4. Create a Groq API credential in n8n using Bearer Auth.
5. Enter the raw API key without an additional Bearer prefix.
6. Import `workflows/agents/AGT-01-supervisor-agent.json`.
7. Bind the local PostgreSQL and Groq credentials.
8. Replace REPLACE_WITH_CHANNEL_PROFILE_UUID in Set Supervisor Config.
9. Set provider to groq and model_id to openai/gpt-oss-120b.
10. Select the updated SYS-01 workflow as Error Workflow.
11. Execute and verify the five persisted tasks and token metadata.

The request node uses strict JSON Schema structured output and
a 60000 ms timeout. Check available model and quota limits before use.

The exported Bearer Auth credential reference may retain a previous
display name. Rebind the correct local credential after importing.

AGT-01 runs manually in draft-plan-only mode.
The plan must remain not_dispatched and publication_authorized false.
A completed plan is not a human approval.

Keep temporary controlled-error and provider smoke-test workflows
unpublished and excluded from repository exports.

### AGT-02 Configuration

1. Apply migrations 001–011 in order.
2. Grant SELECT, INSERT and UPDATE on `research_agent_runs` and
   `research_agent_reports` to the application role.
3. Complete RES-06 and AGT-01 for the selected channel profile.
4. Import `workflows/agents/AGT-02-research-agent.json`.
5. Bind the local PostgreSQL and Groq Bearer Auth credentials.
6. Replace REPLACE_WITH_CHANNEL_PROFILE_UUID in Set Research Agent Config.
7. Set provider to groq.
8. Set model_id to openai/gpt-oss-120b.
9. Select the updated SYS-01 workflow as Error Workflow.
10. Execute and verify report persistence, source counts and token metadata.

AGT-02 selects an eligible completed supervisor plan and runs manually.
It does not modify the supervisor dispatch status.
Reports remain unverified drafts with pending human review.

### AGT-02 Troubleshooting

- If run creation returns no record, verify the configured profile,
  provider, model_id, database identity and latest supervisor plan.
- If source-reference validation fails, inspect the structured model output.
- Never bypass validation or fabricate missing citations.
- Strengthen the prompt when required and retry only after checking
  the failed run status.
- A failed manual execution may leave a running database record.
- Confirm the exact execution has terminated and no report was persisted
  before performing a targeted manual recovery.
- Never mark all running records as failed without individual verification.
- Automated stale-run recovery remains planned.


### AGT-03 Configuration

1. Apply migrations 001–012 in order.
2. Grant the application role SELECT on `research_agent_report_reviews`.
3. Grant SELECT, INSERT and UPDATE on `scriptwriter_agent_runs`
   and `scriptwriter_agent_scripts`.
4. Complete RES-06, AGT-01 and AGT-02 for the selected channel profile.
5. Have an authorized human reviewer inspect the research report and
   original sources before recording a review decision through the
   authorized database administration process.
6. Record the approved report snapshot, reviewer identifier,
   review notes, decision and review timestamp.
7. Import `workflows/agents/AGT-03-scriptwriter-agent.json`.
8. Bind the local PostgreSQL and Groq Bearer Auth credentials.
9. Replace REPLACE_WITH_CHANNEL_PROFILE_UUID and
   REPLACE_WITH_RESEARCH_REVIEW_UUID in Set Scriptwriter Config.
10. Set provider to groq and model_id to openai/gpt-oss-120b.
11. Set target_duration_seconds to 45 for the tested Shorts configuration.
12. Select the updated SYS-01 workflow as Error Workflow.
13. Enable Always Output Data on the run creation, context loading,
    script persistence and run completion database nodes.
14. Execute and verify saved segments, claim records and provider metadata.

The review UUID must identify an actual approved research report
for the configured channel profile. An arbitrary UUID or a fabricated
approval must not be used.

AGT-03 supports direct manual execution and synchronous invocation through SCR-01. The approved report snapshot must match the
current report before a script is generated and persisted.

Generated scripts remain unverified drafts with pending fact-checking
and human script review. A completed run is not publication approval.

### AGT-03 Troubleshooting

- Verify the research review decision and approved snapshot when
  run creation or context loading returns no record.
- Do not grant the application role permission to create its own approvals.
- If generated text fails validation, inspect the structured narration_units and on_screen_units contract and deterministic claim reconstruction.
- Never disable claim-text or source-reference validation.
- Check the exact failed execution and script persistence status
  before performing targeted manual recovery.
- Keep the updated central error-handler query intact for all sixteen
  supported run tables and image-generation and footage-search request tracking.
- Unpublish temporary controlled-error workflows after testing.
- Actual voiceover duration and independent factual accuracy
  require downstream verification.
- Long-form script generation remains untested.


### AGT-04 Configuration

1. Apply migrations 001–025 in order, including revision and human review references and the required application-role permissions.
2. Grant SELECT, INSERT and UPDATE on `fact_check_agent_runs`
   to the application role.
3. Grant SELECT and INSERT on `fact_check_agent_reports`.
4. Complete AGT-03 using a valid approved research report.
5. Select a completed scriptwriter run with a pending-review script.
6. Import `workflows/agents/AGT-04-fact-checking-agent.json`.
7. Bind the local PostgreSQL and Groq Bearer Auth credentials.
8. Replace the portable configuration placeholders in
   Set Fact Check Config:

   - `REPLACE_WITH_CHANNEL_PROFILE_UUID`
   - `REPLACE_WITH_SCRIPTWRITER_SCRIPT_UUID`
   - `REPLACE_WITH_SCRIPT_REVISION_UUID`

   For `script_revision_id`, use the exact string `original`
   to assess version 1, or an eligible revision UUID to assess
   version 2 or 3. Keep the configuration field type as String.
9. Set provider to groq and model_id to openai/gpt-oss-120b.
10. Set prompt_version to fact_check_agent_v1.
11. Select the updated SYS-01 workflow as Error Workflow.
12. Enable Always Output Data on the run creation, context loading,
    report persistence and run completion database nodes.
13. Execute and verify segment coverage, registered claim coverage,
    verdict counts, recommendation and provider token metadata.

AGT-04 supports direct-manual execution and SCR-03 snapshot-bound sub-workflow invocation using supplied curated research evidence.
The stored assessment snapshot must match the selected
original or revised script.

For revised assessment, the revision must belong to the original
script and its revision run must be completed. The approved
research snapshot and original evidence must remain consistent.

Expected version metadata:

| Input | Version | Revision reference |
|---|---|---|
| original | 1 | null |
| Matching V2 revision UUID | 2 | Selected UUID |
| Matching V3 revision UUID | 3 | Selected UUID |

Completion verification must confirm matching script snapshots,
report version linkage and preserved review restrictions.
The upstream research approval must remain valid.

A completed report retains pending_review status and does not
authorize publication or subsequent production stages.

### AGT-04 Troubleshooting

- Verify the selected script UUID and channel profile association.
- Confirm that `script_revision_id` is `original` or a matching
  revision UUID, not an unresolved placeholder.
- Invalid or unmatched revision selectors must return no eligible
  run. They must not silently select the original script.
- Preserve text-based selection before UUID conversion.
- Confirm version identity, selected snapshot and report linkage.
- Confirm that the scriptwriter run is completed.
- Confirm that research approval and report snapshots match.
- Check PostgreSQL JSON extraction operators when comparing text.
- Reject unknown source references and missing registered assessments.
- Preserve the original text and normalization audit record when
  recovering an added terminal period.
- Investigate inconsistent model verdicts through human review.
- Do not interpret successful structural validation as factual approval.
- Confirm that all ten run-table updates are present in SYS-01 after migration 014.
- Inspect the exact execution and persisted report before manually
  recovering a stale run.
- Keep temporary controlled-error workflows unpublished after testing.
- Long-form evidence assessment remains untested.

### AGT-04 Recommendation Handling

- additional_research_required indicates evidence gaps requiring review.
- revision_required indicates unresolved editorial or assessment issues.
- ready_for_human_review indicates eligibility for human review only.

All recommendations require human oversight.
Independent source retrieval and downstream approval enforcement
remain pending.

### SCR-04 Script Revision Configuration

#### Database Prerequisites

Apply application migrations 001 through 016 in order.

Migration file:

`database/migrations/014_create_script_revision.sql`

For an existing installation with migrations 001 through 013
already applied, execute migration 014 from the repository root.

```bash
docker compose exec -T postgres sh -c \
'psql -U "$POSTGRES_USER" -d youtube_agent_app -v ON_ERROR_STOP=1' \
< database/migrations/014_create_script_revision.sql
```

Grant the application role the required permissions.

```sql
GRANT SELECT, INSERT, UPDATE
ON public.script_revision_runs
TO youtube_app;

GRANT SELECT, INSERT
ON public.script_revision_reports
TO youtube_app;

GRANT SELECT, INSERT
ON public.script_revisions
TO youtube_app;
```

Confirm that the application role retains the required
read permissions on upstream research, scriptwriter
and fact-check tables.

#### Workflow Import

1. Apply migrations 014 through 016 and required permissions.
2. Import the updated SYS-01 Central Error Handler.
3. Import `workflows/scripts/SCR-04-script-revision.json`.
4. Reconnect the PostgreSQL application credential.
5. Reconnect the Groq Bearer Auth credential.
6. Select SYS-01 as the error workflow.
7. Configure local channel profile and original script UUIDs.
8. Keep the Controlled Error Test workflow unpublished.

Apply migration 014 before activating the updated SYS-01
because its shared SQL references the revision run table.

#### Configuration Values

| Parameter | Required value |
|---|---|
| channel_profile_id | Existing channel profile UUID |
| scriptwriter_script_id | Eligible original script UUID |
| input_version | 2 for human-directed V2-to-V3 revision |
| input_script_revision_id | Eligible V2 revision UUID |
| human_review_id | Recorded V2 revision-required human review UUID |
| provider | groq |
| model_id | openai/gpt-oss-120b |
| prompt_version | script_revision_v1 |

Replace the portable placeholders locally.

- `REPLACE_WITH_CHANNEL_PROFILE_UUID`
- `REPLACE_WITH_SCRIPTWRITER_SCRIPT_UUID`
- `REPLACE_WITH_INPUT_SCRIPT_REVISION_UUID`
- `REPLACE_WITH_HUMAN_REVIEW_UUID`

Keep environment-specific UUIDs out of repository exports.

#### Execution Prerequisites

- Completed AGT-03 scriptwriter run.
- Explicitly approved human research report.
- Matching approved research snapshot.
- Original Shorts draft awaiting review.
- Completed AGT-04 reports matching the original script.
- Eligible revision or additional-research findings.
- For V1-to-V2, no existing V2 for the selected original script.
- For V2-to-V3, an exact V2 snapshot and matching human revision-required decision, with no existing V3.
- No unfinished revision run for the same input version.

#### Expected Successful Result

- Revision run status is completed.
- Verification status is passed.
- Separate V2 or V3 record exists.
- Original version 1 remains unchanged.
- Finding coverage is reconciled.
- Revised claims require fresh fact-checking.
- Review status remains pending_review.
- Downstream dispatch and publication remain unauthorized.

#### Revised-script Reassessment

After SCR-04 completes, configure AGT-04 with the same original
script UUID and the newly saved revision UUID.

Execute AGT-04 manually and confirm:

- script_version_number is 2 or 3, matching the selected revision.
- script_input_type is revised.
- The revision reference matches the selected revision.
- Verification status is passed.
- Review status remains pending_review.
- Fact-check approval, downstream dispatch authorization and
  publication authorization remain false.

Manual V3 supplied-evidence human approval is implemented. Separate script approval is implemented through APR-02. AGT-05 enforces the creative approval gate. AGT-06 prepares SEO drafts from eligible context. V4+ cycles, authenticated review interfaces and subsequent production approval remain pending.

#### Troubleshooting

- An empty run-creation result may indicate an ineligible
  script, an existing revision or an unfinished run.
- Confirm that the approved research snapshot still matches.
- Confirm that linked fact-check reports match the original script.
- Verify that every required revision segment is returned.
- Inspect registered claim text and source references.
- Review rejected frequency wording and unsupported claims.
- Inspect pacing warnings independently of structural success.
- Check Always Output Data on all four Postgres nodes.
- Confirm the revision failure update in SYS-01.

Use another eligible original script for an independent
end-to-end execution. Preserve existing revision history.

For failed manual executions, inspect the n8n execution,
database run and saved revision records before recovery.

### Human Fact-Check Review Database Configuration

Apply the remaining unapplied migrations in order using the trusted
database administrator account.

- database/migrations/015_create_script_fact_check_reviews.sql
- database/migrations/016_add_human_review_revision_linkage.sql

Do not reapply already applied migrations.

~~~bash
docker compose exec -T postgres sh -c 'psql -U "$POSTGRES_USER" -d youtube_agent_app -v ON_ERROR_STOP=1' < database/migrations/015_create_script_fact_check_reviews.sql
~~~

~~~bash
docker compose exec -T postgres sh -c 'psql -U "$POSTGRES_USER" -d youtube_agent_app -v ON_ERROR_STOP=1' < database/migrations/016_add_human_review_revision_linkage.sql
~~~

Configure the application role using the administrator account.

~~~sql
REVOKE ALL
ON public.script_fact_check_reviews,
   public.script_fact_check_review_reports
FROM youtube_app;

GRANT SELECT
ON public.script_fact_check_reviews,
   public.script_fact_check_review_reports
TO youtube_app;
~~~

Confirm SELECT is permitted and INSERT, UPDATE and DELETE are denied.

#### Tested V2-to-V3 Workflow

1. Select completed V2 and matching fact-check reports.
2. Record the human revision-required decision and required changes.
3. Configure SCR-04 with input_version 2, V2 UUID and human review UUID.
4. Execute SCR-04 and verify the separate V3 snapshot.
5. Configure AGT-04 with the original script and V3 revision UUID.
6. Execute AGT-04 and verify report persistence and lineage.
7. Obtain an explicit human fact-check decision.
8. Record the decision and report snapshot using an administrator transaction.
9. Verify snapshot integrity and SELECT-only application permissions.

V1-to-V2 was tested before the V3 integration. A clean live regression
using the updated exports remains pending.

Do not treat provider recommendations as human approval.
Do not automatically reassess already approved scripts.
Separate script approval is implemented through APR-02. Downstream execution and publication authorization remain separate requirements.


### APR-02 Script Approval Configuration

Apply Migration 017 only if it has not already been applied.

~~~bash
docker compose exec -T postgres sh -c 'psql -U "$POSTGRES_USER" -d youtube_agent_app -v ON_ERROR_STOP=1' < database/migrations/017_create_script_approval.sql
~~~

Configure application permissions through the trusted database
administrator account.

~~~sql
REVOKE ALL
ON public.script_approval_decisions,
   public.script_approval_candidates,
   public.script_creative_approval_gate
FROM youtube_app;

GRANT SELECT
ON public.script_approval_decisions,
   public.script_approval_candidates,
   public.script_creative_approval_gate
TO youtube_app;
~~~

Confirm that SELECT is granted and INSERT, UPDATE and DELETE are
denied for the application role.

Import the APR-02 workflow from:

workflows/approvals/APR-02-script-approval.json

Configure the PostgreSQL credential and SYS-01 error workflow reference.

Replace the portable profile, script and human fact-check review UUIDs.
Set the corresponding script version number.

Execute manually and verify:

1. The candidate matches the recorded human fact-check approval.
2. Creative planning remains blocked before editorial approval.
3. Obtain an explicit human editorial decision.
4. Persist the decision through an administrator transaction.
5. Preserve exact script, review and report references.
6. Execute APR-02 again and confirm the resulting approval gate.

For approved scripts, creative_planning_authorized must be true.
Automatic dispatch and publication authorization must remain false.

The recorded V3 path passed pre-approval and post-approval tests.
Keep the APR-02 workflow inactive for manual execution.


### AGT-05 Creative Agent Configuration

Apply Migration 018 only if it has not already been applied.

~~~bash
docker compose exec -T postgres sh -c 'psql -U "$POSTGRES_USER" -d youtube_agent_app -v ON_ERROR_STOP=1' < database/migrations/018_create_creative_agent.sql
~~~

Configure the application role using the database administrator.

~~~sql
REVOKE ALL
ON public.creative_agent_eligible_context,
   public.creative_agent_runs,
   public.creative_agent_plans
FROM youtube_app;

GRANT SELECT
ON public.creative_agent_eligible_context
TO youtube_app;

GRANT SELECT, INSERT
ON public.creative_agent_runs,
   public.creative_agent_plans
TO youtube_app;

GRANT UPDATE (
    response_id,
    prompt_tokens,
    completion_tokens,
    total_tokens,
    status,
    failed_stage,
    completed_at,
    failed_at
)
ON public.creative_agent_runs
TO youtube_app;
~~~

Import the workflow:

`workflows/agents/AGT-05-creative-agent.json`

Import or update the current sixteen-run-table and two-request-table SYS-01 Central Error Handler after applying migrations through 024.

Configure the PostgreSQL and existing Groq Bearer Auth credentials.
Select SYS-01 as the error workflow.

Replace the portable channel profile UUID and script approval UUID.
Set the corresponding approved script version number.

Execute manually using an eligible creative approval context.

Verify the creative run, persisted scenes, asset requirement counts,
review warnings and final completion status.

A completed creative run is not permission to generate media.
Review the proposed visuals, original script wording, licensing
requirements and pacing restrictions before further production.

Keep AGT-05 inactive for manual execution.
Keep temporary Controlled Error Test workflows unpublished outside tests.


### AGT-06 SEO Agent Configuration

Apply Migration 019 only if it has not already been applied.

~~~bash
docker compose exec -T postgres sh -c 'psql -U "$POSTGRES_USER" -d youtube_agent_app -v ON_ERROR_STOP=1' < database/migrations/019_create_seo_agent.sql
~~~

Configure the application role through the database administrator.

~~~sql
REVOKE ALL
ON public.seo_agent_eligible_context,
   public.seo_agent_runs,
   public.seo_agent_metadata
FROM youtube_app;

GRANT SELECT
ON public.seo_agent_eligible_context
TO youtube_app;

GRANT SELECT, INSERT
ON public.seo_agent_runs,
   public.seo_agent_metadata
TO youtube_app;

GRANT UPDATE (
    response_id,
    prompt_tokens,
    completion_tokens,
    total_tokens,
    status,
    failed_stage,
    completed_at,
    failed_at
)
ON public.seo_agent_runs
TO youtube_app;
~~~

Import the SEO Agent workflow:

`workflows/agents/AGT-06-seo-agent.json`

Import or update the current sixteen-run-table and two-request-table Central Error Handler after applying migrations through 024:

`workflows/shared/SYS-01-central-error-handler.json`

Configure the PostgreSQL and existing Groq Bearer Auth credentials.
Select SYS-01 as the error workflow.

Replace the following portable configuration values:

- REPLACE_WITH_CHANNEL_PROFILE_UUID
- REPLACE_WITH_SCRIPT_APPROVAL_UUID
- REPLACE_WITH_CREATIVE_PLAN_UUID

Set the corresponding approved script version.
Select a description citation reference from the assigned supervisor
task sources. The recorded V3 example uses S3.

Execute manually using an eligible SEO context.

Verify the approved script and creative dependency, metadata character
limits, tags, source citation, normalization audit and run completion.

Metadata remains pending human review. A completed SEO run does not
authorize creative production, automatic dispatch or publication.

Keep AGT-06 inactive for manual execution. Keep the temporary
Controlled Error Test workflow unpublished outside testing.

### AGT-07 Analytics Agent Configuration

AGT-07 supports synthetic validation only. Do not supply actual
channel or video performance data.

Apply Migration 020 only if it has not already been applied.

~~~bash
docker compose exec -T postgres sh -c 'psql -U "$POSTGRES_USER" -d youtube_agent_app -v ON_ERROR_STOP=1' < database/migrations/020_create_analytics_agent.sql
~~~

Configure database permissions through the trusted administrator role.

~~~sql
REVOKE ALL
ON public.analytics_agent_input_snapshots,
   public.analytics_agent_eligible_context,
   public.analytics_agent_runs,
   public.analytics_agent_reports
FROM youtube_app;

GRANT SELECT
ON public.analytics_agent_input_snapshots,
   public.analytics_agent_eligible_context
TO youtube_app;

GRANT SELECT, INSERT
ON public.analytics_agent_runs,
   public.analytics_agent_reports
TO youtube_app;

GRANT UPDATE (
    response_id,
    prompt_tokens,
    completion_tokens,
    total_tokens,
    status,
    failed_stage,
    completed_at,
    failed_at
)
ON public.analytics_agent_runs
TO youtube_app;
~~~

Create a synthetic fixture using the administrator account.
Replace the profile UUID placeholder with an existing profile UUID.

~~~sql
INSERT INTO public.analytics_agent_input_snapshots (
    channel_profile_id,
    fixture_label,
    snapshot_version,
    data_origin,
    test_only,
    live_data_verified,
    period_start,
    period_end,
    metric_records
)
VALUES (
    'REPLACE_WITH_CHANNEL_PROFILE_UUID'::uuid,
    'AGT-07 synthetic analytics validation v1',
    'analytics_fixture_v1',
    'synthetic_test_fixture',
    TRUE,
    FALSE,
    '2026-12-01',
    '2026-12-07',
    '[
      {"fixture_id":"FIXTURE-001","topic_label":"Synthetic topic A: AI basics","duration_seconds":45,"views":1200,"watch_time_seconds":28800,"likes":60,"comments":12,"shares":8},
      {"fixture_id":"FIXTURE-002","topic_label":"Synthetic topic B: AI misconceptions","duration_seconds":50,"views":800,"watch_time_seconds":28000,"likes":72,"comments":16,"shares":12},
      {"fixture_id":"FIXTURE-003","topic_label":"Synthetic topic C: AI tools","duration_seconds":40,"views":2000,"watch_time_seconds":30000,"likes":50,"comments":6,"shares":4},
      {"fixture_id":"FIXTURE-004","topic_label":"Synthetic topic D: zero-view test","duration_seconds":45,"views":0,"watch_time_seconds":0,"likes":0,"comments":0,"shares":0}
    ]'::jsonb
)
RETURNING id;
~~~

Reuse the existing fixture if it has already been created.

Import the workflow:

`workflows/agents/AGT-07-analytics-agent.json`

Import or update:

`workflows/shared/SYS-01-central-error-handler.json`

Configure the existing PostgreSQL and Groq Bearer Auth credentials.
Select SYS-01 as the workflow error handler and verify the saved setting.

Replace:

- REPLACE_WITH_CHANNEL_PROFILE_UUID
- REPLACE_WITH_ANALYTICS_FIXTURE_UUID

Keep `analysis_scope` set to `synthetic_test_only`.

Execute manually and verify:

1. Four synthetic input records are reconciled.
2. Total views equal 4000.
3. Total watch time equals 86800 seconds.
4. Total interactions equal 240.
5. Average watch time per view equals 21.70 seconds.
6. Interactions per 100 views equals 6.00.
7. Both zero-view ratios remain null.
8. Findings, recommendations and snapshots are persisted and verified.
9. Production analytics, growth, dispatch and publication flags remain false.

Keep AGT-07 inactive for manual execution.
Temporary controlled-error workflows must remain unpublished outside testing.

Actual YouTube Analytics ingestion and production recommendations
remain unsupported.


### SCR-01 Script Generation Configuration

No additional database migration or external provider is required.

1. Ensure existing application migrations through 020 are applied.
2. Confirm that an eligible human-approved research report exists.
3. Import or update the AGT-03 workflow from:

   workflows/agents/AGT-03-scriptwriter-agent.json

4. Preserve the original manual branch and the validated
   sub-workflow input branch.
5. Configure the existing PostgreSQL and Groq credentials.
6. Import SCR-01 from:

   workflows/scripts/SCR-01-script-generation.json

7. Select AGT-03 in the Execute Scriptwriter Agent node.
8. If workflow IDs differ after import, reselect the correct
   local AGT-03 workflow.
9. Verify the SYS-01 error workflow reference for both workflows.
10. Replace portable profile and research-review UUIDs.
11. Configure the provider, model and target duration.
12. Enable Wait for Sub-Workflow Completion.
13. Keep both workflows inactive for manual execution.

The tested configuration uses Groq, openai/gpt-oss-120b
and a 45-second Shorts draft.

The five mapped child input fields are:

- channel_profile_id
- research_review_id
- provider
- model_id
- target_duration_seconds

Execute SCR-01 manually and verify:

1. AGT-03 receives the validated configuration.
2. Approved research snapshot checks pass.
3. The model returns structured text units.
4. Narration and claim records are constructed deterministically.
5. The draft and provider metadata are persisted.
6. Expected, saved and verified counts match.
7. SCR-01 completion verification passes.
8. Structural validation and fact-checking remain required.
9. Human script approval and publication authorization remain false.

Do not reuse prior script approval identifiers for a new draft.
Actual audio duration and factual correctness require additional
verification.

If execution fails, inspect the child execution and its
corresponding scriptwriter run before retrying.


### SCR-02 Script Validation Configuration

SCR-02 reuses the existing application database and requires
no additional migration or external API provider.

1. Ensure application migrations through 020 are applied.
2. Confirm that an eligible script draft exists.
3. Import the workflow from:

   workflows/scripts/SCR-02-script-validation.json

4. Bind the existing PostgreSQL application credential.
5. Configure SYS-01 as the Error Workflow.
6. Replace the portable channel-profile and script UUIDs.
7. Set validation_version to script_validation_v1.
8. Configure the selected script version.
9. Keep Always Output Data enabled for context loading.
10. Keep Stop Workflow enabled for validation failures.
11. Save the workflow without publishing it.

Configuration fields:

| Field | Purpose |
|---|---|
| channel_profile_id | Selected channel profile |
| scriptwriter_script_id | Original script identifier |
| script_revision_id | original or matching revision UUID |
| script_version_number | Explicit version number: 1, 2 or 3 |
| validation_version | script_validation_v1 |

For V1, set script_revision_id to original and
script_version_number to 1.

For V2 or V3, supply the matching revision UUID and version.

The saved query parameter expression must have one expression
prefix, not a duplicated leading equals sign.

Execute the workflow and verify:

- verification_status is passed.
- structural_validation_passed is true.
- Segment, claim and source counts match the selected script.
- Narration word counts and estimated speaking speed match.
- Pacing warnings remain available for editorial review.
- Independent source verification and actual audio timing are false.
- No new approvals or publication authorization are granted.

A context-not-found error indicates an ineligible or mismatched
selection. Inspect configuration and existing snapshots rather
than relax validation guards.

The workflow does not save a separate application validation
report or modify the selected script.

Review validation output from the relevant n8n execution.

Live V1, V2, V3 and mismatched-version tests passed.
Long-form validation, live normalization fallback and a dedicated
SCR-02 error-handler execution test remain outstanding.

### SCR-03 Fact-Checking Configuration

SCR-03 requires the existing application schema through Migration 020. For the current full project, apply migrations 001–025 in order.
No additional migration is introduced by SCR-03.

Import or update the following workflows:

- workflows/scripts/SCR-02-script-validation.json
- workflows/agents/AGT-04-fact-checking-agent.json
- workflows/scripts/SCR-03-fact-checking.json

Bind the existing PostgreSQL and Groq credentials where required.
Configure the SYS-01 error workflow reference for all three workflows.

Verify that the Execute Script Validation and Execute Fact-checking
Agent nodes reference the correct imported child workflows.
Enable synchronous completion and typed input mapping.

Configure SCR-03 using:

| Field | Value |
|---|---|
| channel_profile_id | Eligible channel profile UUID |
| scriptwriter_script_id | Original script UUID |
| script_revision_id | original or matching revision UUID |
| script_version_number | Number: 1, 2 or 3 |
| validation_version | script_validation_v1 |
| provider | groq |
| model_id | openai/gpt-oss-120b |
| prompt_version | fact_check_agent_v1 |

Use the original selector for version 1 and the matching
revision UUID for versions 2 or 3.

Keep the fingerprint and structural_validation_passed fields
dynamically mapped from the validated context.

Save all workflows without publishing them.

Execute SCR-03 manually and verify:

- Structural validation passed.
- Snapshot binding mode is validated_snapshot.
- Script snapshot fingerprints match.
- Claim counts reconcile.
- Fact-checking completed successfully.
- Review status remains pending_review.
- Fact-check approval and publication authorization remain false.

A recommendation of revision_required or additional_research_required
does not indicate a technical workflow failure.

If AGT-04 reports Missing fact-check context identifiers,
inspect the selected version, fingerprint and run creation output.
Do not weaken the database guard to bypass rejection.

The incorrect-fingerprint test must not create a new application
run or assessment report.

Repeated successful assessments create additional reports.
Do not rerun the complete workflow unnecessarily when inspecting
an existing assessment result.

V1 and V2 orchestration passed live testing. V3 orchestration,
fresh direct-manual AGT-04 regression and live regression after
the corrected dynamic Boolean mapping remain outstanding.


### MED-01 Storyboard Configuration

#### Prerequisites

- Completed AGT-03 script generation.
- Recorded human fact-check approval for the selected script version.
- Separate APR-02 script approval for creative planning.
- Completed AGT-05 creative plan matching the approved script.
- Application database migrations through 021.

Apply Migration 021 only if it has not already been applied.

~~~bash
docker compose exec -T postgres sh -c 'psql -U "$POSTGRES_USER" -d youtube_agent_app -v ON_ERROR_STOP=1' < database/migrations/021_create_media_storyboard.sql
~~~

Configure application permissions using the trusted database
administrator account.

~~~sql
REVOKE ALL
ON public.media_storyboard_eligible_context,
   public.media_storyboard_runs,
   public.media_storyboards
FROM youtube_app;

GRANT SELECT
ON public.media_storyboard_eligible_context,
   public.media_storyboard_runs,
   public.media_storyboards
TO youtube_app;

GRANT INSERT
ON public.media_storyboard_runs,
   public.media_storyboards
TO youtube_app;

GRANT UPDATE (
    status,
    completed_at,
    failed_at,
    failed_stage
)
ON public.media_storyboard_runs
TO youtube_app;
~~~

Verify that the application role cannot update context snapshots
or storyboard payloads and cannot delete storyboard records.

#### Workflow Import

Import or update:

- `workflows/shared/SYS-01-central-error-handler.json`
- `workflows/media/MED-01-storyboard-creation.json`

The current exported Central Error Handler requires migrations through 024.

Bind the PostgreSQL credential to the four database nodes.
Configure SYS-01 as the MED-01 error workflow.

In Set Storyboard Config, replace:

- REPLACE_WITH_CHANNEL_PROFILE_UUID
- REPLACE_WITH_SCRIPT_APPROVAL_UUID
- REPLACE_WITH_CREATIVE_AGENT_PLAN_UUID

Set the matching numeric script_version_number.
Use storyboard_version `storyboard_v1`.

No additional LLM provider or API credential is required.

Keep MED-01 inactive and execute manually.

#### Verification

Confirm:

1. Exact approved script and creative plan context.
2. Matching scene, asset and warning counts.
3. Continuous millisecond timeline.
4. Matching context and storyboard snapshots.
5. Completed run with pending human review.
6. All production authorization flags remain false.

For the tested V3 sample, expect four scenes, twelve asset
requirements, eight warnings and a 45000-millisecond timeline.

A mismatched version must fail without creating a new run.
Restore the correct configuration after negative testing.

For controlled failure testing, use the separate temporary
test workflow and confirm matching error-log linkage.
Unpublish the test workflow immediately after testing.

Do not enable actual media generation based solely on a
successful MED-01 execution.

### MED-02 Image Generation Configuration

#### Prerequisites

- Completed MED-01 storyboard for an eligible approved script.
- Separate human approval of the exact image draft scope.
- Separate provider and request authorization.
- Cloudflare Workers AI credential.
- Operator-confirmed free billing plan and available quota.

#### Database Setup

Apply the following migrations in order only if they have not
already been applied:

~~~bash
docker compose exec -T postgres sh -c 'psql -U "$POSTGRES_USER" -d youtube_agent_app -v ON_ERROR_STOP=1' < database/migrations/022_create_media_image_scope_approval.sql
~~~

~~~bash
docker compose exec -T postgres sh -c 'psql -U "$POSTGRES_USER" -d youtube_agent_app -v ON_ERROR_STOP=1' < database/migrations/023_create_media_image_generation.sql
~~~

Use the trusted database administrator to record human decisions.
Do not grant authorization-table INSERT or UPDATE privileges to
the n8n application role.

The application role requires SELECT on the image scope,
authorization, eligibility and request candidate objects.

Grant SELECT and INSERT on the generation run, request and
generated image tables. Use restricted column-level UPDATE
permissions for the run and request lifecycle fields required
by the reviewed workflow SQL.

Do not grant unrestricted table-level UPDATE or DELETE access.

#### Provider Configuration

1. Create an appropriately scoped Cloudflare Workers AI API token.
2. Store it in an n8n Bearer Auth credential.
3. Record the account reference using the trusted authorization process.
4. Verify provider connectivity and the approved model catalog.
5. Confirm the billing plan and available quota before authorization.

Model: `@cf/black-forest-labs/flux-1-schnell`.

The tested request policy permits four asset requests,
one request per asset and four diffusion steps.

Never add the raw token to the HTTP request URL or workflow JSON.

#### Workflow Import

Import or update:

- `workflows/media/MED-02-image-generation.json`
- `workflows/shared/SYS-01-central-error-handler.json`

Apply migrations through 024 before importing the updated
Central Error Handler.

Bind the PostgreSQL credential and Cloudflare Bearer Auth credential.

Set SYS-01 as the MED-02 error workflow.
Publish the corrected SYS-01 revision and verify its active version.

Keep MED-02 inactive.

In Set Image Generation Config, replace:

- `REPLACE_WITH_CHANNEL_PROFILE_UUID`
- `REPLACE_WITH_GENERATION_AUTHORIZATION_UUID`

Set the matching numeric script version and
generation version `image_generation_v1`.

#### HTTP Request Configuration

- Method: POST.
- Authentication: Generic Bearer Auth credential.
- Account and model: authorized database context.
- Request body: reserved prompt and authorized diffusion steps.
- Full response: enabled.
- Response format: JSON.
- Timeout: 120000 milliseconds.
- Follow redirects: disabled.
- Never error: disabled.
- Retry on fail: disabled.
- Stop on error: enabled.

#### Preflight and Execution

Verify the exact workflow connections, typed configuration,
SQL parameter mappings, credential references and authorization gates.

Perform rollback-based synthetic integration tests before any
authorized live execution.

Execute the complete workflow manually only when the explicit
authorization is unused and sufficient free quota is confirmed.

Do not execute the HTTP node independently, replay a completed
request or retry an uncertain provider response automatically.

#### Verification

The recorded live execution 390 produced:

- Four completed requests.
- Four unique JPEG images.
- 1024 x 1024 dimensions for each image.
- 1323854 total persisted bytes.
- Matching SHA-256 fingerprints and request linkage.
- Completed run and pending-review images.

Extract review files outside the repository.
Use a local image decoder to verify complete decoding and
compare file fingerprints against stored database hashes.

The development check used Pillow in an isolated uv environment.

#### Troubleshooting

- If no eligible context is returned, inspect the approval lineage
  and generation authorization without bypassing validation.
- If a request fails, inspect the exact execution and reservation state.
- If error tracking is incomplete, verify SYS-01 is active and its
  saved revision matches its published revision.
- Do not reset request reservations to force another provider call.
- Preserve original error logs during authorized run recovery.
- Keep temporary controlled-error tests unpublished outside testing.

A completed generation run does not approve the images for
production. Visual review, licensing verification and 9:16
composition remain required before rendering authorization.

### MED-03 Footage Collection Configuration

#### Prerequisites

- Completed MED-01 storyboard for an eligible approved script.
- Application migrations through Migration 024.
- Existing PostgreSQL application-role credential.
- Current SYS-01 Central Error Handler.
- Separate human search authorization for a positive stock
  footage search.
- An appropriately authorized Pixabay API credential for
  live provider requests.

A storyboard with no stock footage requirements must use
the `none` search authorization selector. No provider
request is required for this path.

#### Database Setup

Apply Migration 024 only if it has not already been applied.

~~~bash
docker compose exec -T postgres sh -c 'psql -U "$POSTGRES_USER" -d youtube_agent_app -v ON_ERROR_STOP=1' < database/migrations/024_create_media_footage_collection.sql
~~~

The migration is transactional. Do not reapply it after
successful installation.

The application role requires SELECT on:

- `media_footage_eligible_context`
- `media_footage_scope_candidates`
- `media_footage_search_authorizations`
- `media_footage_search_approved_context`
- `media_footage_collection_runs`
- `media_footage_search_requests`
- `media_footage_search_cache`
- `media_footage_fresh_cache`
- `media_footage_candidates`

Grant INSERT only on collection runs, search requests and
response-cache records.

For a fresh installation, the relevant restricted write grants
are:

~~~sql
GRANT INSERT ON
    public.media_footage_collection_runs,
    public.media_footage_search_requests,
    public.media_footage_search_cache
TO youtube_app;

GRANT UPDATE (
    status,
    completed_at,
    failed_at,
    failed_stage
)
ON public.media_footage_collection_runs
TO youtube_app;

GRANT UPDATE (
    status,
    completed_at,
    failed_at,
    failed_stage,
    response_cache_id
)
ON public.media_footage_search_requests
TO youtube_app;
~~~

Keep human authorization records read-only to the application
role. Do not grant unrestricted UPDATE or DELETE access.

#### Provider Configuration

Configure a Pixabay API credential in n8n using Generic
Query Auth authentication.

- Credential name: Pixabay Free API.
- Credential parameter name: key.
- Credential value: the operator's Pixabay API key.

Keep the key inside credential storage. Do not include it
in workflow parameters, Git exports or documentation.

Confirm the current provider terms and free usage limits
before authorizing a real search.

#### Workflow Import and Setup

Import or update:

- `workflows/media/MED-03-footage-collection.json`
- `workflows/shared/SYS-01-central-error-handler.json`

Apply all required migrations through 024 before importing
the current Central Error Handler.

Bind the local PostgreSQL and Pixabay Query Auth credentials.

Set SYS-01 as the MED-03 error workflow. Publish SYS-01
and verify that its saved and published version identifiers match.

Keep MED-03 inactive for controlled manual execution.

In Set Footage Collection Config, replace:

- REPLACE_WITH_CHANNEL_PROFILE_UUID
- REPLACE_WITH_STORYBOARD_UUID

Set the matching numeric script version and collection version
`footage_collection_v1`.

Use `none` for a storyboard without stock footage requirements.
For a positive search, use an exact eligible authorization
identifier from the trusted human approval process.

#### HTTP Request Configuration

- Method: GET.
- Endpoint: https://pixabay.com/api/videos/
- Authentication: n8n Query Auth.
- Query parameters: reserved request payload only.
- Search policy: pixabay_video_search_v1.
- Language: en.
- Video type: film.
- Safe search: true.
- Page: 1.
- Results per page: 5.
- Order: popular.
- Full response: enabled.
- Response format: JSON.
- Timeout: 30000 milliseconds.
- Redirects: disabled.
- Automatic retries: disabled.
- Never error: disabled.
- HTTP error output: sanitized failure node.
- Cache lifetime: 24 hours.

#### Preflight and Execution

Audit workflow connections, SQL parameter mappings,
credential references, JavaScript syntax and database guards.

Perform rollback-only fixture tests before a real positively
authorized search.

Execute the entire workflow manually. Do not independently
execute the provider HTTP node or replay an existing reservation.

A positive live search requires a genuine eligible stock
footage requirement and exact human search authorization.

Do not create synthetic approvals for real external searches.
Synthetic fixture authorizations must remain rollback-only.

#### Recorded Verification

Execution 394 completed with `not_required`.

- Four storyboard scenes.
- Twelve asset requirements.
- Eight preserved review warnings.
- Zero stock footage requirements.
- Zero external search requests.
- Zero cache records or footage candidates.
- Verified context and count reconciliation.

Controlled execution 392 produced a failed run with
a matching centralized error log.

Synthetic positive and negative integration tests verified
request reservation, response persistence, cache reuse,
candidate reconciliation and failure handling.

All synthetic records were rolled back.

#### Troubleshooting

- Missing eligibility: verify the storyboard snapshot and script
  approval without bypassing database guards.
- Missing positive authorization: stop execution and resolve
  the human scope approval requirement.
- Existing fresh cache: use the cache-hit branch.
- Failed or uncertain external reservation: preserve its state;
  do not retry automatically.
- Incorrect failure tracking: verify the active SYS-01 revision.
- Keep temporary controlled-error tests unpublished.

Actual Pixabay connectivity, credential validity and live
response compatibility remain unverified. Footage selection,
asset licensing verification and actual downloads remain pending.

No rendering, automatic dispatch or publication is authorized.


### MED-04 Local Voice Generation Setup

#### Prerequisites

- Completed immutable MED-01 storyboard and approved script.
- Application migrations through Migration 025.
- Separate human narration generation authorization.
- Current active SYS-01 Central Error Handler.
- Local CPU inference resources and Docker Compose.

The optional TTS worker uses `compose.tts.yaml` and is not
started by the base Compose configuration.

#### Environment Secrets

Add the following variables to the private `.env` file:

- `TTS_WORKER_TOKEN`
- `TTS_WORKER_DB_PASSWORD`

Generate separate 64-character hexadecimal secrets using
`openssl rand -hex 32`. Preserve existing secrets when restarting
an existing installation.

Keep only placeholders in `.env.example`.
Do not expose the token or database password in documentation,
exported workflows, shell history or logs.

#### Model Artifact Setup

On a fresh installation, download the pinned model artifacts
outside the repository and verify their fingerprints.

~~~bash
(
set -euo pipefail

MODEL_DIR="$HOME/.cache/youtube-automation-agent/med04/models"
mkdir -p "$MODEL_DIR"
cd "$MODEL_DIR"

BASE="https://github.com/thewh1teagle/kokoro-onnx/releases/download/model-files-v1.1"

curl --fail --location --proto '=https' --proto-redir '=https' \
  "$BASE/kokoro-v1.0.int8.onnx" \
  -o kokoro-v1.0.int8.onnx.part

echo "ae315a79b623f244700e4afb9246c46a26066782e049ba174bf3ba433970ee9c  kokoro-v1.0.int8.onnx.part" |
sha256sum -c -

mv kokoro-v1.0.int8.onnx.part kokoro-v1.0.int8.onnx

curl --fail --location --proto '=https' --proto-redir '=https' \
  "$BASE/voices-v1.0.bin" \
  -o voices-v1.0.bin.part

echo "bca610b8308e8d99f32e6fe4197e7ec01679264efed0cac9140fe9c29f1fbf7d  voices-v1.0.bin.part" |
sha256sum -c -

mv voices-v1.0.bin.part voices-v1.0.bin
)
~~~

Do not download or replace verified artifacts unnecessarily.
Model artifacts and generated audio are not committed to Git.

#### Database Setup

Apply Migration 025 once, after the preceding migrations:

~~~bash
docker compose exec -T postgres sh -c \
'exec psql -U "$POSTGRES_USER" -d youtube_agent_app -v ON_ERROR_STOP=1' \
< database/migrations/025_create_media_voice_generation.sql
~~~

Do not reapply an already installed migration.

For a fresh installation, the PostgreSQL administrator must
create the dedicated worker role and assign its password to
match the private environment value. In an interactive owner
psql session, create the role only if it does not already exist:

~~~sql
CREATE ROLE youtube_tts_worker
LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE
NOINHERIT NOREPLICATION NOBYPASSRLS
CONNECTION LIMIT 2;

SET password_encryption = 'scram-sha-256';

\password youtube_tts_worker
~~~

The password prompt must receive the same value as
`TTS_WORKER_DB_PASSWORD`. Do not expose that value in an SQL
command or printed output.

Grant the restricted worker permissions:

~~~sql
GRANT CONNECT ON DATABASE youtube_agent_app TO youtube_tts_worker;

GRANT USAGE ON SCHEMA public TO youtube_tts_worker;

GRANT EXECUTE ON FUNCTION
    public.claim_media_voice_request(UUID, TEXT)
TO youtube_tts_worker;
~~~

The worker role must not have direct application table access.
The claim function must not be executable by the public or
the application role.

Configure the application role using the following scoped grants:

~~~sql
GRANT SELECT ON
    public.media_voice_eligible_context,
    public.media_voice_generation_authorizations,
    public.media_voice_generation_eligible_context,
    public.media_voice_request_candidates,
    public.media_voice_generation_runs,
    public.media_voice_generation_requests,
    public.media_generated_voice_audio
TO youtube_app;

GRANT INSERT (
    generation_authorization_id,
    storyboard_id,
    authorization_snapshot,
    n8n_execution_id,
    generation_version,
    execution_mode,
    expected_request_count,
    status
)
ON public.media_voice_generation_runs TO youtube_app;

GRANT INSERT (
    voice_generation_run_id,
    generation_authorization_id,
    sequence_number,
    scene_id,
    segment_id,
    narration_text,
    narration_sha256,
    estimated_duration_ms,
    request_payload,
    status
)
ON public.media_voice_generation_requests TO youtube_app;

GRANT INSERT (
    voice_generation_request_id,
    voice_generation_run_id,
    generation_authorization_id,
    segment_id,
    n8n_execution_id,
    narration_sha256,
    provider,
    model_id,
    model_sha256,
    voices_sha256,
    voice_id,
    language_code,
    speed,
    audio_bytes,
    audio_sha256,
    audio_mime_type,
    audio_encoding,
    sample_rate_hz,
    channel_count,
    bits_per_sample,
    frame_count,
    duration_ms,
    byte_count,
    inference_ms,
    audio_peak,
    worker_response_metadata
)
ON public.media_generated_voice_audio TO youtube_app;

GRANT UPDATE (
    status, completed_at, failed_at, failed_stage
)
ON public.media_voice_generation_runs TO youtube_app;

GRANT UPDATE (
    status, completed_at, failed_at, failed_stage
)
ON public.media_voice_generation_requests TO youtube_app;

GRANT EXECUTE ON FUNCTION
    public.media_voice_wav_metadata_matches(BYTEA, INTEGER)
TO youtube_app;
~~~

Verify effective permissions, including inherited grants, before
running the workflow. The application role cannot create or
modify human authorizations or directly claim worker requests.

Grant statements do not substitute for reviewing pre-existing
role permissions. Human authorization remains administrator-only.

#### Build and Start the Worker

~~~bash
docker compose -f compose.yaml -f compose.tts.yaml --profile tts build tts-worker
~~~

Validate the configuration without printing resolved secrets:

~~~bash
docker compose -f compose.yaml -f compose.tts.yaml --profile tts config --quiet
~~~

Start only the optional worker:

~~~bash
docker compose -f compose.yaml -f compose.tts.yaml --profile tts up -d --no-deps --no-build --pull never --wait --wait-timeout 180 tts-worker
~~~

Verify health through the internal endpoint at
`http://tts-worker:8000/health` from the n8n network.

#### n8n Configuration

Import or update:

- `workflows/media/MED-04-voice-generation.json`
- `workflows/shared/SYS-01-central-error-handler.json`

Map PostgreSQL application-role credentials and a Bearer Auth
credential named `Local Kokoro TTS Worker`.

The credential contains `TTS_WORKER_TOKEN` without a manually
added Bearer prefix. Do not embed the token in node parameters.

Replace the profile and voice generation authorization placeholders
with real eligible identifiers. Do not reuse a consumed live
authorization.

HTTP configuration:

- POST `http://tts-worker:8000/v1/narration`.
- JSON body: reserved request UUID and n8n execution identifier.
- Full JSON response and status enabled.
- 240000 ms timeout, no redirects and no automatic retries.
- Error output routed to the sanitized failure Code node.

Publish the updated SYS-01 handler and verify its active version.
Keep MED-04 inactive for controlled manual execution.

#### Verification and Operation

Before live generation:

- Verify model and container integrity.
- Verify worker health and authentication rejection.
- Audit the eighteen nodes, SQL mappings and JavaScript guards.
- Test rollback-only SQL and synthetic audio response fixtures.
- Verify approved narration fingerprints and unused authorization.
- Execute the full workflow once, not individual inference nodes.

Execution 399 generated four WAV drafts. Database integrity
and independent full PCM decoding passed. The measured total
duration was 47319 milliseconds.

Extract review WAV files outside the repository. Verify image
or audio file fingerprints against stored database metadata
and preserve original artifacts.

The worker can be stopped after generation:

~~~bash
docker compose -f compose.yaml -f compose.tts.yaml --profile tts stop tts-worker
~~~

#### Troubleshooting and Restrictions

- Worker startup failure: verify model checksums, credentials,
  database role permissions and available CPU/memory.
- Phonemizer shared-library loading failure: verify the bounded
  executable `/tmp` mount required by the tested runtime.
- HTTP 401: inspect the Bearer Auth configuration.
- HTTP 409: inspect the request identity and one-time claim state.
- A failed or uncertain live execution must not be automatically
  retried. Preserve request and error history.
- Do not overwrite the original generated narration files.

Human audio review identified a slight microphone-like ping
artifact. Investigate its source and perform separate,
non-destructive cleanup if needed.

Audio licensing, timeline alignment, final rendering and
publication remain unauthorized.
