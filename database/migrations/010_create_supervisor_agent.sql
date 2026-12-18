BEGIN;

CREATE TABLE IF NOT EXISTS public.supervisor_agent_runs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    research_brief_id UUID NOT NULL
        REFERENCES public.research_briefs(id)
        ON DELETE RESTRICT,

    n8n_execution_id TEXT,

    provider TEXT NOT NULL
        CHECK (length(btrim(provider)) > 0),

    model_id TEXT NOT NULL
        CHECK (length(btrim(model_id)) > 0),

    prompt_version TEXT NOT NULL DEFAULT 'supervisor_v1',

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
    failed_at TIMESTAMPTZ
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_supervisor_agent_execution
ON public.supervisor_agent_runs(n8n_execution_id)
WHERE n8n_execution_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_supervisor_agent_brief
ON public.supervisor_agent_runs(
    research_brief_id, created_at DESC
);

CREATE TABLE IF NOT EXISTS public.supervisor_agent_plans (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    supervisor_run_id UUID NOT NULL UNIQUE
        REFERENCES public.supervisor_agent_runs(id)
        ON DELETE CASCADE,

    plan_version TEXT NOT NULL DEFAULT 'supervisor_v1',

    plan_payload JSONB NOT NULL
        CHECK (jsonb_typeof(plan_payload) = 'object'),

    task_count INTEGER NOT NULL
        CHECK (task_count BETWEEN 1 AND 10),

    research_review_status TEXT NOT NULL
        CHECK (research_review_status IN (
            'pending_review', 'reviewed'
        )),

    dispatch_status TEXT NOT NULL DEFAULT 'not_dispatched'
        CHECK (dispatch_status IN (
            'not_dispatched', 'dispatched', 'blocked'
        )),

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CHECK (
        CASE
            WHEN jsonb_typeof(plan_payload->'tasks') = 'array'
            THEN jsonb_array_length(
                plan_payload->'tasks'
            ) = task_count
            ELSE FALSE
        END
    )
);

COMMIT;
