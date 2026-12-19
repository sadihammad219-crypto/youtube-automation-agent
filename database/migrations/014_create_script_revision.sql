BEGIN;

CREATE TABLE IF NOT EXISTS public.script_revision_runs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    scriptwriter_script_id UUID NOT NULL
        REFERENCES public.scriptwriter_agent_scripts(id)
        ON DELETE RESTRICT,

    input_script_snapshot JSONB NOT NULL
        CHECK (
            jsonb_typeof(input_script_snapshot) = 'object'
        ),

    input_version INTEGER NOT NULL
        DEFAULT 1
        CHECK (input_version >= 1),

    n8n_execution_id TEXT,

    provider TEXT NOT NULL
        CHECK (length(btrim(provider)) > 0),

    model_id TEXT NOT NULL
        CHECK (length(btrim(model_id)) > 0),

    prompt_version TEXT NOT NULL
        DEFAULT 'script_revision_v1',

    response_id TEXT,

    prompt_tokens INTEGER
        CHECK (prompt_tokens >= 0),

    completion_tokens INTEGER
        CHECK (completion_tokens >= 0),

    total_tokens INTEGER
        CHECK (total_tokens >= 0),

    status TEXT NOT NULL DEFAULT 'running'
        CHECK (
            status IN ('running', 'completed', 'failed')
        ),

    failed_stage TEXT,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMPTZ,
    failed_at TIMESTAMPTZ,

    UNIQUE (id, scriptwriter_script_id, input_version),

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
    uq_script_revision_runs_execution
ON public.script_revision_runs(n8n_execution_id)
WHERE n8n_execution_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS
    idx_script_revision_runs_script_created
ON public.script_revision_runs(
    scriptwriter_script_id,
    created_at DESC
);

CREATE TABLE IF NOT EXISTS public.script_revision_reports (
    revision_run_id UUID NOT NULL
        REFERENCES public.script_revision_runs(id)
        ON DELETE CASCADE,

    fact_check_report_id UUID NOT NULL
        REFERENCES public.fact_check_agent_reports(id)
        ON DELETE RESTRICT,

    report_payload_snapshot JSONB NOT NULL
        CHECK (
            jsonb_typeof(report_payload_snapshot) = 'object'
        ),

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    PRIMARY KEY (
        revision_run_id,
        fact_check_report_id
    )
);

CREATE INDEX IF NOT EXISTS
    idx_script_revision_reports_fact_check
ON public.script_revision_reports(fact_check_report_id);

CREATE TABLE IF NOT EXISTS public.script_revisions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    revision_run_id UUID NOT NULL UNIQUE,

    scriptwriter_script_id UUID NOT NULL
        REFERENCES public.scriptwriter_agent_scripts(id)
        ON DELETE RESTRICT,

    input_version INTEGER NOT NULL
        CHECK (input_version >= 1),

    version_number INTEGER NOT NULL
        CHECK (version_number >= 2),

    revision_version TEXT NOT NULL
        DEFAULT 'script_revision_v1',

    content_format TEXT NOT NULL
        CHECK (
            content_format IN ('shorts', 'long_form')
        ),

    estimated_duration_seconds INTEGER NOT NULL
        CHECK (estimated_duration_seconds > 0),

    script_payload JSONB NOT NULL
        CHECK (jsonb_typeof(script_payload) = 'object'),

    change_log JSONB NOT NULL
        CHECK (
            CASE
                WHEN jsonb_typeof(change_log) = 'array'
                THEN jsonb_array_length(change_log) > 0
                ELSE FALSE
            END
        ),

    segment_count INTEGER NOT NULL
        CHECK (segment_count BETWEEN 1 AND 100),

    claim_count INTEGER NOT NULL
        CHECK (claim_count BETWEEN 1 AND 300),

    review_status TEXT NOT NULL
        DEFAULT 'pending_review'
        CHECK (
            review_status IN (
                'pending_review',
                'reviewed',
                'rejected'
            )
        ),

    fact_check_required BOOLEAN NOT NULL
        DEFAULT TRUE
        CHECK (fact_check_required = TRUE),

    publication_authorized BOOLEAN NOT NULL
        DEFAULT FALSE
        CHECK (publication_authorized = FALSE),

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT fk_script_revision_run
        FOREIGN KEY (
            revision_run_id,
            scriptwriter_script_id,
            input_version
        )
        REFERENCES public.script_revision_runs(
            id,
            scriptwriter_script_id,
            input_version
        )
        ON DELETE RESTRICT,

    CONSTRAINT uq_script_revision_version
        UNIQUE (
            scriptwriter_script_id,
            version_number
        ),

    CONSTRAINT uq_script_revision_identity
        UNIQUE (
            id,
            scriptwriter_script_id
        ),

    CHECK (
        version_number = input_version + 1
    ),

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
    ),

    CHECK (
        script_payload @> '{
            "script_status": "unverified_draft",
            "review_status": "pending_review",
            "fact_check_required": true,
            "human_review_required": true,
            "publication_authorized": false
        }'::JSONB
    )
);

ALTER TABLE public.fact_check_agent_runs
ADD COLUMN IF NOT EXISTS script_revision_id UUID;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conname = 'fk_fact_check_script_revision'
          AND conrelid =
              'public.fact_check_agent_runs'::regclass
    ) THEN

        ALTER TABLE public.fact_check_agent_runs
        ADD CONSTRAINT fk_fact_check_script_revision
        FOREIGN KEY (
            script_revision_id,
            scriptwriter_script_id
        )
        REFERENCES public.script_revisions(
            id,
            scriptwriter_script_id
        )
        ON DELETE RESTRICT;

    END IF;
END
$$;

CREATE INDEX IF NOT EXISTS
    idx_fact_check_agent_runs_revision
ON public.fact_check_agent_runs(script_revision_id)
WHERE script_revision_id IS NOT NULL;

COMMIT;
