BEGIN;

CREATE TABLE IF NOT EXISTS public.fact_check_agent_runs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    scriptwriter_script_id UUID NOT NULL
        REFERENCES public.scriptwriter_agent_scripts(id)
        ON DELETE RESTRICT,

    script_payload_snapshot JSONB NOT NULL
        CHECK (jsonb_typeof(script_payload_snapshot) = 'object'),

    n8n_execution_id TEXT,

    provider TEXT NOT NULL
        CHECK (length(btrim(provider)) > 0),

    model_id TEXT NOT NULL
        CHECK (length(btrim(model_id)) > 0),

    prompt_version TEXT NOT NULL
        DEFAULT 'fact_check_agent_v1',

    response_id TEXT,

    prompt_tokens INTEGER
        CHECK (prompt_tokens >= 0),

    completion_tokens INTEGER
        CHECK (completion_tokens >= 0),

    total_tokens INTEGER
        CHECK (total_tokens >= 0),

    status TEXT NOT NULL DEFAULT 'running'
        CHECK (status IN ('running', 'completed', 'failed')),

    failed_stage TEXT,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMPTZ,
    failed_at TIMESTAMPTZ,

    CHECK (
        total_tokens IS NULL
        OR (
            prompt_tokens IS NOT NULL
            AND completion_tokens IS NOT NULL
            AND total_tokens =
                prompt_tokens + completion_tokens
        )
    )
);

CREATE UNIQUE INDEX IF NOT EXISTS
    uq_fact_check_agent_runs_execution
ON public.fact_check_agent_runs(n8n_execution_id)
WHERE n8n_execution_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS
    idx_fact_check_agent_runs_script_created
ON public.fact_check_agent_runs(
    scriptwriter_script_id,
    created_at DESC
);

CREATE TABLE IF NOT EXISTS public.fact_check_agent_reports (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    fact_check_run_id UUID NOT NULL UNIQUE
        REFERENCES public.fact_check_agent_runs(id)
        ON DELETE CASCADE,

    report_version TEXT NOT NULL
        DEFAULT 'fact_check_agent_v1',

    assessment_scope TEXT NOT NULL
        DEFAULT 'supplied_evidence_only'
        CHECK (assessment_scope = 'supplied_evidence_only'),

    report_payload JSONB NOT NULL
        CHECK (jsonb_typeof(report_payload) = 'object'),

    segment_count INTEGER NOT NULL
        CHECK (segment_count BETWEEN 1 AND 100),

    registered_claim_count INTEGER NOT NULL
        CHECK (registered_claim_count BETWEEN 1 AND 300),

    unregistered_claim_count INTEGER NOT NULL
        CHECK (unregistered_claim_count >= 0),

    assessed_claim_count INTEGER NOT NULL
        CHECK (assessed_claim_count > 0),

    supported_count INTEGER NOT NULL
        CHECK (supported_count >= 0),

    partially_supported_count INTEGER NOT NULL
        CHECK (partially_supported_count >= 0),

    unsupported_count INTEGER NOT NULL
        CHECK (unsupported_count >= 0),

    contradicted_count INTEGER NOT NULL
        CHECK (contradicted_count >= 0),

    not_verifiable_count INTEGER NOT NULL
        CHECK (not_verifiable_count >= 0),

    recommendation TEXT NOT NULL
        CHECK (recommendation IN (
            'ready_for_human_review',
            'revision_required',
            'additional_research_required'
        )),

    review_status TEXT NOT NULL DEFAULT 'pending_review'
        CHECK (review_status IN (
            'pending_review',
            'reviewed',
            'rejected'
        )),

    independent_source_verification BOOLEAN NOT NULL
        DEFAULT FALSE
        CHECK (independent_source_verification = FALSE),

    publication_authorized BOOLEAN NOT NULL
        DEFAULT FALSE
        CHECK (publication_authorized = FALSE),

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CHECK (
        assessed_claim_count =
            registered_claim_count + unregistered_claim_count
    ),

    CHECK (
        assessed_claim_count =
            supported_count
            + partially_supported_count
            + unsupported_count
            + contradicted_count
            + not_verifiable_count
    ),

    CHECK (
        recommendation <> 'ready_for_human_review'
        OR (
            supported_count = assessed_claim_count
            AND unregistered_claim_count = 0
        )
    ),

    CHECK (
        CASE
            WHEN jsonb_typeof(
                report_payload->'claim_assessments'
            ) = 'array'
            THEN jsonb_array_length(
                report_payload->'claim_assessments'
            ) = assessed_claim_count
            ELSE FALSE
        END
    ),

    CHECK (
        CASE
            WHEN jsonb_typeof(
                report_payload->'segment_reviews'
            ) = 'array'
            THEN jsonb_array_length(
                report_payload->'segment_reviews'
            ) = segment_count
            ELSE FALSE
        END
    )
);

CREATE INDEX IF NOT EXISTS
    idx_fact_check_reports_review_created
ON public.fact_check_agent_reports(
    review_status,
    created_at DESC
);

COMMIT;
