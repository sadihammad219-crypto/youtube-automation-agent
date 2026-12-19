BEGIN;

CREATE TABLE IF NOT EXISTS public.research_agent_report_reviews (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    research_agent_report_id UUID NOT NULL UNIQUE
        REFERENCES public.research_agent_reports(id)
        ON DELETE RESTRICT,

    reviewer_identifier TEXT NOT NULL
        CHECK (length(btrim(reviewer_identifier)) > 0),

    decision TEXT NOT NULL
        CHECK (decision IN ('approved', 'rejected')),

    review_notes TEXT NOT NULL
        CHECK (length(btrim(review_notes)) > 0),

    report_version TEXT NOT NULL,

    report_payload_snapshot JSONB NOT NULL
        CHECK (
            jsonb_typeof(report_payload_snapshot) = 'object'
        ),

    reviewed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    UNIQUE (id, decision)
);

CREATE TABLE IF NOT EXISTS public.scriptwriter_agent_runs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    research_review_id UUID NOT NULL,

    research_review_decision TEXT NOT NULL DEFAULT 'approved'
        CHECK (research_review_decision = 'approved'),

    FOREIGN KEY (
        research_review_id,
        research_review_decision
    )
    REFERENCES public.research_agent_report_reviews(id, decision)
    ON DELETE RESTRICT,

    n8n_execution_id TEXT,

    provider TEXT NOT NULL
        CHECK (length(btrim(provider)) > 0),

    model_id TEXT NOT NULL
        CHECK (length(btrim(model_id)) > 0),

    prompt_version TEXT NOT NULL DEFAULT 'scriptwriter_v1',

    response_id TEXT,

    prompt_tokens INTEGER
        CHECK (prompt_tokens >= 0),

    completion_tokens INTEGER
        CHECK (completion_tokens >= 0),

    total_tokens INTEGER
        CHECK (total_tokens >= 0),

    status TEXT NOT NULL DEFAULT 'running'
        CHECK (status IN (
            'running', 'completed', 'failed'
        )),

    failed_stage TEXT,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMPTZ,
    failed_at TIMESTAMPTZ,

    CHECK (
        total_tokens = prompt_tokens + completion_tokens
    )
);

CREATE UNIQUE INDEX IF NOT EXISTS
    uq_scriptwriter_agent_execution
ON public.scriptwriter_agent_runs(n8n_execution_id)
WHERE n8n_execution_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS
    idx_scriptwriter_agent_review
ON public.scriptwriter_agent_runs(
    research_review_id,
    created_at DESC
);

CREATE TABLE IF NOT EXISTS public.scriptwriter_agent_scripts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    scriptwriter_run_id UUID NOT NULL UNIQUE
        REFERENCES public.scriptwriter_agent_runs(id)
        ON DELETE CASCADE,

    script_version TEXT NOT NULL DEFAULT 'scriptwriter_v1',

    content_format TEXT NOT NULL
        CHECK (content_format IN (
            'shorts', 'long_form'
        )),

    estimated_duration_seconds INTEGER NOT NULL
        CHECK (estimated_duration_seconds > 0),

    script_payload JSONB NOT NULL
        CHECK (jsonb_typeof(script_payload) = 'object'),

    segment_count INTEGER NOT NULL
        CHECK (segment_count BETWEEN 1 AND 100),

    claim_count INTEGER NOT NULL
        CHECK (claim_count BETWEEN 1 AND 300),

    review_status TEXT NOT NULL DEFAULT 'pending_review'
        CHECK (review_status IN (
            'pending_review', 'reviewed', 'rejected'
        )),

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CHECK (
        CASE
            WHEN jsonb_typeof(
                script_payload->'segments'
            ) = 'array'
            THEN jsonb_array_length(
                script_payload->'segments'
            ) = segment_count
            ELSE FALSE
        END
    ),

    CHECK (
        CASE
            WHEN jsonb_typeof(
                script_payload->'claims'
            ) = 'array'
            THEN jsonb_array_length(
                script_payload->'claims'
            ) = claim_count
            ELSE FALSE
        END
    )
);

COMMIT;
