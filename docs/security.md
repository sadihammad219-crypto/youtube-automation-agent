# Security Policy and Controls

## 1. Purpose

This document defines security requirements for the YouTube
Automation Agent project.

It covers local infrastructure, credentials, database access,
AI integrations, media assets and YouTube publishing.

The current deployment is for local development. It must not
be considered production-hardened.

## 2. Current Security Configuration

| Control | Current Configuration | Status |
|---|---|---|
| n8n local access | 127.0.0.1:5678 | Configured |
| PostgreSQL host port | Not published | Configured |
| n8n encryption key | Environment variable | Configured |
| Settings file permissions | Enforced | Configured |
| Node environment access | Blocked | Configured |
| .env file permission | 600 | Verified |
| HTTPS | Not configured | Local development only |

## 3. Secrets Management

The following values are sensitive:
- PostgreSQL password.
- n8n encryption key.
- AI provider API keys.
- YouTube OAuth credentials.
- External service access tokens.

Security rules:

1. Never commit `.env` to Git.
2. Keep placeholders only in `.env.example`.
3. Restrict local secret-file permissions.
4. Never paste actual credentials into chat or documentation.
5. Store integration credentials using n8n credentials or an
   approved secret manager.
6. Rotate exposed credentials immediately.

## 4. n8n Encryption Key

The `N8N_ENCRYPTION_KEY` protects credentials stored by n8n.

- Keep the key stable.
- Back it up in a secure location.
- Never commit it to the repository.
- Never regenerate it during routine maintenance.
- Preserve the key when migrating or restoring the n8n instance.

Losing the encryption key can make previously stored credentials
unavailable.

## 5. Network Security

Current local configuration:
- n8n is bound to 127.0.0.1 on port 5678.
- PostgreSQL is accessible internally through the Docker network.
- PostgreSQL port 5432 is not published to the host.

For public deployment:
- Configure HTTPS.
- Enable secure cookies.
- Review reverse-proxy configuration.
- Restrict administrative access.
- Apply appropriate firewall rules.
- Do not expose PostgreSQL publicly.

`N8N_SECURE_COOKIE=false` is permitted only for the current
local HTTP development environment.

## 6. Database Security

- Use a dedicated PostgreSQL application role.
- Use strong database passwords.
- Do not expose database credentials in application logs.
- Keep n8n internal data separate from application data.
- Back up database data regularly.
- Test restoration before relying on backups.

Application database permissions should follow least-privilege
principles.

## 7. AI and External API Security

- Use provider-specific credentials stored securely.
- Never hardcode API keys in workflow nodes.
- Apply API quotas and spending limits.
- Validate model-generated structured output.
- Set appropriate API timeouts and retry policies.
- Avoid logging tokens, authorization headers or sensitive payloads.
- Treat retrieved web content and external documents as untrusted input.

## 8. Workflow Security

- Review workflow permissions before sharing.
- Validate input data before calling external services.
- Restrict sensitive operations to authorized workflows.
- Avoid unnecessary environment-variable access.
- Prevent duplicate uploads and repeated payment-generating operations.
- Maintain execution logs without exposing secrets.
- Review community nodes before installation.

## 9. Media and Copyright Protection

For every media asset, retain available information about:
- Original source or generation provider.
- Licensing and commercial usage rights.
- Asset creation or retrieval date.
- Usage restrictions.
- Required attribution.
- Synthetic-media status, where applicable.

Publicly accessible content must not automatically be treated
as free-to-use content.

## 10. YouTube Publishing Protection

The publishing workflow must require explicit human approval.

Before publication, verify:
- Video content and metadata.
- Thumbnail and description.
- Asset usage rights.
- Visibility and scheduling settings.
- Required synthetic-content disclosures.
- Destination YouTube channel.

Record approval status and publishing results.

## 11. Backup and Recovery

Protect the following:
- PostgreSQL persistent data.
- n8n encryption key.
- Environment configuration.
- Exported workflow files.
- Application data.
- Media asset references and metadata.

Never use `docker compose down -v` for routine shutdown.
It removes named volumes and can destroy persistent data.

## 12. Known Limitations

The current instance is a local development environment.

The following security tasks remain before production deployment:
- HTTPS and reverse-proxy configuration.
- External secret-management strategy.
- Backup and restoration testing.
- Production access-control review.
- External task-runner security configuration.
- API and OAuth permission review.
- Monitoring and security incident procedures.

### YouTube API Data Compliance

- Preserve original API statistics without generating unapproved derived metrics.
- Implement the applicable 30-day refresh or deletion controls for public API data.
- Review historical derived data and associated execution logs before production use.
- Automated retention enforcement and compliance cleanup remain pending.
- RES-05 uses independent editorial assessments rather than YouTube-derived scores.
- RES-06 preserves curated source evidence, source URLs and limitations.
- Treat research material as untrusted data in downstream AI workflows.
- Completed research briefs are not automatically fact-checked or approved for publishing.
- Reference: https://developers.google.com/youtube/terms/developer-policies/

### AGT-01 Supervisor Agent Security

- Keep the Groq API key in an n8n Bearer Auth credential.
- Exclude raw API keys from workflow exports and source control.
- Send independently curated research evidence, not raw YouTube API data.
- Treat research context as untrusted input rather than executable instructions.
- Validate structured output and source references before persistence.
- Assign agent dependencies and approval requirements deterministically.
- Restrict supervisor execution to draft planning without tool dispatch.
- Do not interpret plan completion as human approval or publication authorization.
- Store response identifiers and token counts rather than model reasoning
  in application plan records.
- Review n8n execution records for retained provider responses and sensitive data.
- Keep paid fallback disabled and review provider usage limits.
- Provider data handling, automated retention and production security
  review remain ongoing responsibilities.

### AGT-02 Research Agent Security

- Reuse the securely stored Groq Bearer Auth credential.
- Restrict input to curated research evidence and the assigned task.
- Treat source text and model output as untrusted data.
- Require non-empty and valid source references.
- Reject malformed or unsupported-reference output before persistence.
- Preserve original source claims and limitations separately from AI analysis.
- Do not equate structural validation with factual verification.
- Keep generated reports in an unverified-draft state pending human review.
- Prevent research report completion from authorizing publication.
- Retain provider response identifiers and token counts without storing
  provider reasoning in application report records.
- Recover failed manual runs using verified execution and run identifiers.
- Automated stale-run recovery and execution-data retention remain pending.

### AGT-03 Scriptwriter Agent Security

- Require a separately recorded human research-report approval.
- Restrict approval records to authorized database administration.
- Give the n8n application role read-only access to research review records.
- Verify the approved report snapshot before generation and persistence.
- Treat original research evidence and supervisor instructions as untrusted data.
- Use original curated evidence rather than unverified model-generated analysis
  as the factual basis for script generation.
- Construct claim records deterministically from structured text units.
- Validate exact claim-text membership, source references and output structure.
- Do not equate structural validation with factual accuracy or claim completeness.
- Require downstream checking of full narration and on-screen text.
- Store provider identifiers and token metadata without persisting provider
  reasoning in application script records.
- Keep scripts in an unverified-draft state with pending human review.
- Preserve fact-check requirements and publication_authorized false.
- Replace profile and research review UUIDs with placeholders in exported
  workflow configurations.
- Perform secret scans before committing workflow exports.
- Authenticated reviewer identity, automated stale-run recovery,
  execution-data retention and downstream approval enforcement remain pending.

### AGT-04 Fact-checking Agent Security

- Use the existing n8n Groq Bearer Auth credential.
- Preserve the selected script snapshot for assessment traceability.
- Explicitly distinguish original and revised assessment inputs.
- Validate revision identifiers before UUID conversion.
- Reject invalid or unmatched revisions without automatic V1 fallback.
- Require revision ownership, version identity and a completed revision run.
- Preserve the original script and approved evidence snapshots.
- Verify revision-specific report linkage before completion.
- Verify the upstream approved research report and its snapshot.
- Verify source mappings against the original curated evidence.
- Treat source text, scripts and model responses as untrusted data.
- Exclude internal database identifiers from the model context.
- Reject unknown references and malformed assessment records.
- Require complete coverage of registered claims and script segments.
- Preserve an audit log for permitted punctuation normalization.
- Recalculate verdict counts and recommendations before persistence.
- Limit the application role to SELECT and INSERT on assessment reports.
- Preserve independent_source_verification and publication_authorized
  as false through database constraints.
- Keep generated assessments pending human review.
- Do not use a model recommendation as publishing authorization.
- Enforce human fact-check approval in downstream production workflows.
- Store response IDs and token counts without saving model reasoning
  in application assessment reports.
- Review n8n execution-data retention for sensitive provider responses.
- Replace channel profile, original script and revision UUIDs
  with export placeholders.
- Keep temporary test workflows unpublished after verification.

The application role can insert assessment reports. A separate trusted
approval mechanism is required before relying on review status for
downstream authorization.

Independent verification, authenticated reviewer identity, automated
stale-run recovery and production security hardening remain pending.

### SCR-04 Script Revision Security

#### Research and Evidence Integrity

- Validate the approved human research decision.
- Compare approved report snapshots against stored research.
- Preserve original scripts and curated evidence references.
- Validate linked fact-check report snapshots.
- Require completed assessments matching the selected script.
- Treat model-generated assessments as unverified review signals.

#### Model Input and Output Protection

- Submit targeted segments and necessary curated evidence.
- Treat embedded source instructions as untrusted data.
- Restrict structured output to the expected JSON schema.
- Restrict returned segment identifiers to revision targets.
- Validate registered claims and supplied source references.
- Reject unknown or duplicate segment identifiers.
- Preserve unchanged segments through deterministic reconstruction.
- Record normalization operations and pacing warnings.

Prompt instructions and schema restrictions reduce certain
output risks. Complete factual coverage and prompt-injection
protection require additional controls.

#### Database Protection

- Use parameterized PostgreSQL queries.
- Preserve original scripts through separate revision records.
- Enforce unique version numbers per original script.
- Compare persisted revision payloads with validated input.
- Retain linked assessment snapshots for traceability.
- Restrict completion updates to running records.
- Keep publication authorization disabled.
- Limit revision and linked-report application permissions
  to SELECT and INSERT.

#### Human Approval Protection

Every revised script remains an unverified draft.

| Control | Required state |
|---|---|
| review_status | pending_review |
| fact_check_required | true |
| human_review_required | true |
| automated_fact_checking | false |
| fact_check_approved | false |
| downstream_dispatch_authorized | false |
| publication_authorized | false |

The revision workflow cannot grant human approval.
AGT-04 provides fresh V2/V3 supplied-evidence assessment, but
its model-generated verdicts do not grant human approval.
Separate human decisions are recorded in administrator-written review tables. APR-02 implements a read-only creative planning approval gate consumed by AGT-05. AGT-06 preserves the approved script context and completed creative dependency. Production dispatch requires additional downstream enforcement and authorization.

#### Credential and Export Protection

- Store Groq authentication in n8n credentials.
- Keep raw API keys outside workflow parameters.
- Replace local profile, original script, parent revision and human review UUIDs with portable placeholders.
- Exclude pinned data and workflow sharing metadata.
- Scan exported workflows for known secret patterns.
- Exclude temporary Groq and controlled failure test workflows.
- Keep the controlled production webhook unpublished
  outside authorized testing.

#### Failure Handling and Residual Risks

SYS-01 supports failure recording across seventeen application
run tables and three request tables, covering image generation,
footage searches and voice generation, using matching n8n execution identifiers
and running-status restrictions.

Controlled failure execution 219 verified error-log linkage
without generating a revision for the failed execution.

Execution 250 verified that a failed revised-script assessment
retained its revision reference and matching error record.
The existing SYS-01 handler required no modification. The
temporary controlled-error workflow was unpublished after testing.

Remaining security and reliability work includes independent
factual verification, authenticated approval interfaces,
production-stage enforcement of approval eligibility, execution-data
retention controls, concurrent-run protection and automated
recovery of stale manual executions.

## 13. Security Status

Current project stage: Phase 5 - Media Workflow Development. Production security hardening remains pending.

Local secret handling and network restrictions are configured.
Production security hardening has not yet been completed.

### Human Fact-Check Review Security

- Preserve human decisions separately from AI reports.
- Preserve exact reviewed script and report snapshots.
- Validate linkage through deferred PostgreSQL constraint triggers.
- Enforce one human review per original script version.
- Reject new reviews of superseded versions.
- Require a matching human revision-required decision for V2-to-V3.
- Grant SELECT-only access to the application role on review tables.
- Deny application-role INSERT, UPDATE and DELETE on review tables.
- Keep administrator credentials separate from application credentials.
- Replace parent revision and human review UUIDs with export placeholders.
- Preserve source limitations and publication restrictions.

Database verification confirmed the intended application permissions
and exact V2/V3 snapshot integrity.

V3 human approval covers supplied-evidence fact-check review only.
Separate editorial approval is implemented through APR-02. Authenticated review interfaces, automated retention, production hardening, approval revocation and post-approval reassessment controls remain pending.

### APR-02 Script Approval Security

- Store human editorial decisions separately from scripts and AI reports.
- Require an approved human fact-check review.
- Validate exact script, review and report snapshots.
- Restrict approval scope to creative planning only.
- Grant SELECT-only permissions to youtube_app on approval objects.
- Deny application-role creation or modification of approval decisions.
- Keep the approval workflow read-only and inactive.
- Preserve source references, evidence limitations and fictional labels.
- Never authorize automatic dispatch or publication through APR-02.
- Replace live application UUIDs with portable export placeholders.

Migration 017 implements the approval decision table, candidate view,
creative approval gate and insertion validation.

Pre-approval blocking and post-approval eligibility were verified.
Rejected and revision-required branches, invalid selection execution,
revocation and supersession require further testing or implementation.


### AGT-05 Creative Agent Security

- Require the eligible APR-02 creative planning context.
- Revalidate approval snapshots before saving and completing runs.
- Preserve original approved narration, timing, claims and evidence.
- Restrict application-role updates to execution metadata columns.
- Deny application-role modification or deletion of creative plans.
- Preserve model suggestions separately from approved script content.
- Treat licensing claims and asset availability as unverified.
- Record potentially misleading visual and alternate wording proposals.
- Require human review before downstream media work.
- Keep media generation, automatic dispatch and publication unauthorized.

Controlled failure execution 285 verified the new creative run
failure update and matching error-log linkage. No creative plan
was generated by the failed run.

Administrator access, approval revocation, additional negative tests,
authenticated review interfaces and production hardening remain
outside the current verified scope.


### AGT-06 SEO Agent Security

Migration 019 introduces the eligible SEO context, run records,
metadata drafts and database validation triggers.

- Require the eligible script approval and completed AGT-05 draft.
- Validate supervisor dependency and source references.
- Preserve exact approval and creative context snapshots.
- Restrict application-role updates to execution metadata columns.
- Deny application-role modification or deletion of saved SEO drafts.
- Preserve original model proposals and normalization audit records.
- Append description source URLs from stored evidence.
- Enforce title and description character limits.
- Reject invalid or duplicate tag values.
- Treat generated SEO performance claims as unverified.
- Preserve creative review and human metadata review requirements.
- Prevent automatic dispatch, media generation and publication.
- Replace live profile, approval and creative plan UUIDs in exports.

Controlled failure execution 298 verified matching error-log linkage
without creating a metadata draft. The successful run remained completed.

The existing eleven error-handling integrations are preserved.

Wording detection is heuristic. Known secret-pattern scanning is not
a comprehensive security audit. Invalid approval execution tests,
authenticated review interfaces, revocation and production hardening
remain outstanding.

### AGT-07 Analytics Agent Security

Migration 020 isolates synthetic analytics fixtures from future
authorized live analytics records.

- Require administrator-created synthetic input snapshots.
- Restrict the application role to SELECT on fixtures and eligible context.
- Validate profile linkage, fixture structure and numeric metric values.
- Recalculate numeric evidence using PostgreSQL.
- Preserve null ratios for zero-view records.
- Protect stored run context and reports from application-role modification.
- Restrict run updates to permitted execution metadata columns.
- Preserve original model proposals and normalization records.
- Treat model interpretations and hypothetical experiments as unverified.
- Replace live profile and fixture UUIDs in repository exports.
- Keep production analytics, growth recommendations, automatic dispatch
  and publication unauthorized.

The separate controlled failure execution 311 verified error-log
linkage and preserved the original input context.

The AGT-07 error workflow reference was corrected through the
supported n8n REST API and verified without modifying internal database
records directly. The temporary API key was subsequently revoked.

At the AGT-07 milestone, all thirteen SYS-01 run-table integrations were preserved.

Static export scans passed, but do not constitute a comprehensive
security audit. Independent AGT-07 failure testing, live data
authorization, retention controls and production security hardening
remain outstanding.


### SCR-01 Script Generation Security

- Validate sub-workflow inputs before creating a scriptwriter run.
- Reject invalid identifiers and unsupported provider configuration.
- Preserve the recorded human research approval requirement.
- Verify approved research snapshots and original source references.
- Keep existing parameterized PostgreSQL operations unchanged.
- Reconstruct claim text from validated structured text units.
- Never disable exact claim-text or source-reference checks.
- Reject invalid generated content before script persistence.
- Preserve existing script versions and approval decisions.
- Keep both SCR-01 and AGT-03 inactive for manual execution.
- Verify the child workflow reference and synchronous execution setting.
- Reuse the existing Groq credential without embedding secrets.
- Preserve SYS-01 failure handling across thirteen application run tables.
- Replace live profile and review UUIDs in repository exports.
- Keep fact-check approval, script approval, creative planning,
  automatic dispatch and publication unauthorized for new drafts.

Previous claim-validation failures were rejected without saving
invalid scripts. Static secret and application UUID scans passed
for both updated workflow exports.

Deterministic construction prevents text-membership mismatches,
but does not prove factual correctness or complete claim coverage.

Authenticated reviewer interfaces, execution-data retention,
concurrent-run safeguards and production security hardening
remain outstanding.


### SCR-02 Script Validation Security

- Use parameterized read-only script context queries.
- Verify profile ownership and explicit version selection.
- Reject mismatched script and revision identifiers.
- Require completed upstream runs and approved research snapshots.
- Validate revision parent and V3 human review relationships.
- Preserve immutable original research context.
- Verify stored source evidence against approved original sources.
- Validate registered claim ownership and exact-text membership.
- Permit controlled normalization only with matching revision audit records.
- Reject invalid segment sequence, timing and claim references.
- Keep structural validation separate from factual verification.
- Never modify stored scripts, research approvals or editorial decisions.
- Do not grant new creative planning or publication authorization.
- Keep the workflow inactive for manual execution.
- Preserve the existing thirteen-table Central Error Handler.
- Replace live application UUIDs with portable placeholders in exports.

A mismatched revision UUID and version number was rejected.
Six in-memory invalid payload variants were also rejected.

The query parameter expression and error workflow reference
were corrected and successfully verified through export audit.

SCR-02 does not grant additional database privileges.

No external API credentials or new database migration are required.

Static secret scans passed. Independent production security review,
execution-data retention and SCR-02-specific error handler execution
testing remain outstanding.

### SCR-03 Snapshot-Bound Fact-Checking Security

- Validate explicit script identity and version selection.
- Require successful SCR-02 structural validation.
- Compute the fingerprint from the stored PostgreSQL JSONB
  representation using SHA-256 and UTF-8 encoding.
- Pass the validation result through typed sub-workflow inputs.
- Reject mismatched fingerprints before fact-check run insertion.
- Reconcile the completed assessment snapshot with the validated
  script fingerprint.
- Preserve existing parameterized database queries and guards.
- Distinguish direct-manual AGT-04 execution from validated-snapshot
  execution.
- Keep existing human review and approval records unchanged.
- Preserve the existing thirteen-table Central Error Handler.
- Keep all three workflows inactive for manual execution.
- Replace live application UUIDs in repository exports.
- Reuse stored credentials without embedding API secrets.
- Grant no automatic dispatch, creative planning or publication
  permission through SCR-03.

A deliberately incorrect fingerprint was rejected without
creating a new run or assessment report. Static configuration
and secret-pattern scans passed.

Snapshot fingerprint matching verifies stored-content consistency,
not authenticated reviewer identity or independent factual truth.

Validation execution identifiers and caller-provided approval
flags must not be treated as authentication credentials.
The reusable workflow interface must remain restricted to trusted
orchestration contexts.

The final dynamic Boolean mapping was verified in the export.
A new live regression after that correction remains outstanding.

Authenticated review interfaces, execution-data retention,
concurrent-run hardening and production security review remain
pending.


### MED-01 Storyboard Security

Migration 021 introduces a separate deterministic storyboard
planning boundary.

#### Approval and Context Protection

- Require matching human-approved script and creative plan lineage.
- Recheck eligibility before run creation and storyboard persistence.
- Validate the exact stored context and storyboard snapshots.
- Reject mismatched script versions.
- Preserve approved narration, claims, source evidence and warnings.
- Treat all visual descriptions as unverified creative proposals.
- Prevent creative planning approval from authorizing media generation.

#### Database Permissions

- Grant SELECT on storyboard context, runs and storyboard drafts.
- Grant INSERT only on the storyboard run and draft tables.
- Restrict UPDATE to permitted run lifecycle columns.
- Deny application-role modification of stored context snapshots.
- Deny application-role modification or deletion of storyboard drafts.
- Validate run transitions and storyboard persistence using triggers.

#### Execution and Export Protection

- Use parameterized PostgreSQL queries.
- Require successful manifest validation before saving a storyboard.
- Reconcile persisted storyboard integrity before completion.
- Keep MED-01 inactive for manual execution.
- Replace live application UUIDs with portable placeholders.
- Remove pinned data and unnecessary execution metadata from exports.
- Preserve credential references without embedding secrets.
- Keep the controlled-error webhook unpublished outside testing.

At the MED-01 milestone, SYS-01 supported fourteen application run tables.
Controlled failure execution 377 verified matching error-log
linkage and preserved the failed storyboard run context.

The previous thirteen-component SQL was preserved. A fresh
live regression of those integrations remains outstanding.

#### Production Authorization Boundary

MED-01 itself does not authorize storyboard approval, actual media
generation, rendering, automatic dispatch or publication.

The eight recorded creative review warnings remain unresolved.
No asset licensing, visual accuracy or actual audio timing
verification has been performed.

Separate human media approval and downstream authorization
enforcement are required before actual media production.

Known secret-pattern scans passed, but do not constitute
a comprehensive security audit.

### MED-02 Image Generation Security

#### Approval and Spending Controls

- Require exact storyboard, script and asset snapshot lineage.
- Record human scope approval separately from provider authorization.
- Restrict generation to four approved original illustration assets.
- Permit one request reservation per approved asset.
- Block duplicate live generation runs for the same authorization.
- Reject unauthorized request payload modifications.
- Disable automatic retries and paid fallback.
- Require operator confirmation of the free plan and available quota.
- Do not interpret a human billing attestation as independent billing verification.

#### Credential and HTTP Protection

- Store the Cloudflare API token in an n8n Bearer Auth credential.
- Never include API tokens in workflow JSON exports or documentation.
- Load the authorized account reference from database context.
- Restrict requests to the approved provider and model.
- Disable HTTP redirects and unauthorized TLS certificate acceptance.
- Use a bounded HTTP timeout.
- Do not enable pagination, proxy overrides or automatic retries.

#### Database and Artifact Protection

Migration 022 protects immutable image scope approval records.
Migration 023 protects authorization snapshots, generation runs,
request payloads and generated image bytes.

- Human authorization objects are read-only to the application role.
- Grant INSERT only on required generation run, request and image tables.
- Restrict UPDATE to explicitly permitted lifecycle columns.
- Deny application-role deletion of generation evidence.
- Validate request reservations and run completion using database triggers.
- Validate image headers, Base64 encoding and size limits before storage.
- Store bounded BYTEA values with byte counts and SHA-256 fingerprints.
- Extract local review artifacts outside the Git repository.

#### Failure Handling

At the MED-02 milestone, SYS-01 tracked fifteen application run tables and
image-generation request failures.

A stale published error-handler revision was detected during
controlled execution 386. The saved handler was published,
and the stale run was reconciled using its original error log.

Controlled execution 388 verified the corrected active handler.

Request-level failure handling was separately verified in a
rolled-back SQL integration test without external API requests.

Verify the saved and published SYS-01 revisions match after
configuration changes. Keep temporary controlled tests unpublished.

#### Residual Risks

- Trusted n8n editor access remains necessary because direct HTTP
  node execution or manual replay can bypass normal reservation sequencing.
- Database reservation limits are not independent provider-side
  request or billing counters.
- Execution history may retain encoded image response data.
- Production retention, storage isolation and concurrency hardening
  remain outstanding.
- Automated stale-run recovery and full prior-integration regression
  remain pending.
- Full image decoding does not establish visual safety or licensing.

MED-02 remains inactive for manual execution.
Generated images remain pending human review and licensing verification.
Rendering, automatic dispatch and publication remain unauthorized.

### MED-03 Footage Collection Security

#### Authorization and Request Boundaries

- Require immutable storyboard and approved script context.
- Permit positive search only for stock footage asset requirements.
- Require exact human search authorization and approved query.
- Complete zero-footage storyboards without external searches.
- Enforce one external request reservation per authorization.
- Restrict search responses to a maximum of five candidates.
- Reuse fresh matching responses from the 24-hour cache.
- Restrict repeated external searches after recent reservations,
  including failed reservations.
- Disable automatic retries and paid fallback.
- Do not treat search authorization as footage download permission.

#### Credential and Transport Protection

- Store the Pixabay API key in an n8n-managed Query Auth credential.
- Use the credential-managed parameter named `key`.
- Never embed the raw key in a URL, exported JSON or documentation.
- Restrict the request to the configured HTTPS video search endpoint.
- Use a 30000-millisecond HTTP timeout.
- Disable redirects, automatic retries and unauthorized TLS acceptance.
- Do not enable proxy overrides or automatic pagination.
- Route provider HTTP failures through a sanitized error node.

The raw HTTP execution history may contain sensitive request
details, including query authentication information.
Restrict editor and execution-history access and apply an
appropriate retention policy.

#### Database Integrity

Migration 024 protects search authorization snapshots,
request payloads, response-cache records and lifecycle transitions.

- Human authorization records are read-only to `youtube_app`.
- Permit INSERT only on collection runs, search requests
  and validated response-cache records.
- Restrict UPDATE to permitted run/request lifecycle columns
  and authorized response-cache linkage.
- Deny application-role modification of cached responses.
- Deny application-role deletion of stored evidence.
- Validate provider metadata and source/rendition URL patterns.
- Verify cache linkage and candidate integrity before completion.

URL and metadata validation do not establish licensing rights,
content accuracy or permission to download and use footage.

#### Failure Handling

At the MED-03 milestone, SYS-01 supported sixteen application run tables and two
request tables.

Controlled execution 392 verified actual error-trigger execution
and matching failed footage collection run persistence.

A rollback-only SQL test verified both collection and search
request failure transitions using the actual SYS-01 query.

Unrelated runs remained unchanged. No failed test request
produced a footage candidate.

Keep the temporary controlled test unpublished outside testing.
Verify the SYS-01 saved and published revisions match.

#### Residual Risks and Limitations

- Actual Pixabay connectivity and credential validity remain untested.
- Live provider response compatibility is not independently verified.
- Trusted-editor changes and direct-node execution can bypass
  normal workflow sequencing.
- Reservations are not independent provider billing or quota counters.
- Full cache-expiry and concurrency testing remain pending.
- Production log retention and automated stale-run recovery remain pending.
- Secret-pattern scans are not comprehensive security audits.
- Broader prior-integration live regression remains pending.

MED-03 remains inactive for controlled manual execution.

Footage selection, licensing verification, downloads, paid usage,
rendering, automatic dispatch and publication remain unauthorized.


### MED-04 Local Voice Generation Security

#### Authorization and Request Integrity

- Require an administrator-recorded generation authorization.
- Bind the authorization to exact storyboard and narration snapshots.
- Permit one live run per generation authorization.
- Limit reservations to approved narration segments in sequence.
- Require one authorized request claim before local inference.
- Reject modified narration, unauthorized voice settings and replay.
- Preserve terminal run, request and audio records.
- Never automatically retry a consumed or uncertain worker claim.
- Require separate downstream review and production authorization.

#### Worker Authentication and Database Permissions

The `TTS_WORKER_TOKEN` and `TTS_WORKER_DB_PASSWORD` values
must remain in the private `.env` file and must never be committed.

n8n stores the worker token in its Bearer Auth credential storage.
Only the reserved request UUID and n8n execution identifier
are sent in the HTTP request body.

The dedicated `youtube_tts_worker` role has restricted login
privileges and executes the authorized request-claim function.
It has no direct application table access.

The `youtube_app` role can read eligible context, reserve
authorized requests and insert validated audio records.
It cannot create human authorizations, directly claim worker
requests or modify immutable narration and audio bytes.

Migration 025 enforces these lifecycle and integrity boundaries
through constraints, triggers and a restricted claim function.

#### Container and Transport Protection

- Local CPU inference without an external narration API.
- Non-root container user.
- Read-only root filesystem and model volume.
- Dropped Linux capabilities and no-new-privileges.
- CPU, memory and process limits.
- No host-published TTS worker port.
- Fixed model and voice artifact SHA-256 fingerprints.
- One inference at a time and disabled automatic HTTP retries.
- Sanitized failure messages without logging raw credentials.

The phonemizer runtime requires a bounded executable `/tmp`
filesystem to load a temporary shared library. This is a
deliberate compatibility exception to filesystem hardening.

Internal worker HTTP is restricted to the trusted Docker
development environment. No independent egress isolation,
TLS protection or public production API security is established.

Privileged Docker users can inspect service configuration and
environment values. Docker and n8n editor access must therefore
remain restricted to authorized operators.

#### Audio Persistence and Failure Handling

Persisted WAV audio is bounded, fingerprinted and linked to
the exact reserved narration request. Independent SHA-256,
WAV metadata and complete PCM decoding checks were verified.

SYS-01 now integrates seventeen application run tables and
three request tables, for twenty failure update targets.

Voice run failure handling precedes dependent request failure
updates to follow the worker claim lock order.

The actual controlled n8n failure and rollback-only claimed
request failure tests passed. This does not establish complete
concurrent execution or interruption recovery guarantees.

#### Remaining Security and Review Work

- Protect raw execution history containing Base64 audio and metadata.
- Establish execution and media retention policies.
- Complete concurrency, replay and interruption recovery testing.
- Investigate the human-reported ping-like sound without overwriting
  original generated audio.
- Complete human audio, licensing and timeline alignment review.
- Require explicit new authorization for any permitted regeneration.
- Keep MED-04 and temporary controlled tests unpublished.
- Stop the optional TTS worker when it is not needed.

Successful draft generation does not provide publication approval.
Voice cloning, paid usage, automatic retries, rendering, automatic
dispatch and publication remain unauthorized.
