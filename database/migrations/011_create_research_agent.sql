BEGIN;

CREATE TABLE IF NOT EXISTS public.research_agent_runs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    supervisor_plan_id UUID NOT NULL
        REFERENCES public.supervisor_agent_plans(id)
        ON DELETE RESTRICT,

    n8n_execution_id TEXT,

    provider TEXT NOT NULL
        CHECK (length(btrim(provider)) > 0),

    model_id TEXT NOT NULL
        CHECK (length(btrim(model_id)) > 0),

    prompt_version TEXT NOT NULL DEFAULT 'research_agent_v1',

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
    uq_research_agent_execution
ON public.research_agent_runs(n8n_execution_id)
WHERE n8n_execution_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS
    idx_research_agent_plan
ON public.research_agent_runs(
    supervisor_plan_id,
    created_at DESC
);

CREATE TABLE IF NOT EXISTS public.research_agent_reports (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    research_agent_run_id UUID NOT NULL UNIQUE
        REFERENCES public.research_agent_runs(id)
        ON DELETE CASCADE,

    report_version TEXT NOT NULL
        DEFAULT 'research_agent_v1',

    report_payload JSONB NOT NULL
        CHECK (jsonb_typeof(report_payload) = 'object'),

    source_count INTEGER NOT NULL
        CHECK (source_count BETWEEN 2 AND 50),

    review_status TEXT NOT NULL DEFAULT 'pending_review'
        CHECK (review_status IN (
            'pending_review', 'reviewed', 'rejected'
        )),

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CHECK (
        CASE
            WHEN jsonb_typeof(
                report_payload->'source_assessments'
            ) = 'array'
            THEN jsonb_array_length(
                report_payload->'source_assessments'
            ) = source_count
            ELSE FALSE
        END
    )
);

COMMIT;
