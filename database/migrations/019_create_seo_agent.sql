BEGIN;

CREATE VIEW public.seo_agent_eligible_context
WITH (security_invoker = true)
AS
SELECT
    c.channel_profile_id,
    c.script_approval_id,
    c.script_version_number,
    c.supervisor_plan_id,
    r.id AS creative_agent_run_id,
    cp.id AS creative_agent_plan_id,
    cp.review_status AS creative_review_status,
    c.script_payload_snapshot,
    cp.plan_payload AS creative_plan_snapshot,
    p.plan_payload->'tasks'->4 AS assigned_task,

    c.context_snapshot || jsonb_build_object(
        'creative_agent_run_id', r.id,
        'creative_agent_plan_id', cp.id,
        'creative_review_status', cp.review_status,
        'creative_plan_snapshot', cp.plan_payload,
        'creative_assigned_task', c.assigned_task,
        'assigned_task', p.plan_payload->'tasks'->4,
        'seo_planning_scope', 'seo_planning_only',
        'creative_plan_approved', FALSE,
        'media_generation_authorized', FALSE
    ) AS context_snapshot

FROM public.creative_agent_eligible_context c

JOIN public.creative_agent_runs r
    ON r.script_approval_id = c.script_approval_id
    AND r.supervisor_plan_id = c.supervisor_plan_id
    AND r.context_snapshot = c.context_snapshot

JOIN public.creative_agent_plans cp
    ON cp.creative_agent_run_id = r.id

JOIN public.supervisor_agent_plans p
    ON p.id = c.supervisor_plan_id

WHERE r.status = 'completed'
    AND r.completed_at IS NOT NULL
    AND cp.plan_version = 'creative_agent_v1'
    AND cp.planning_scope = 'creative_planning_only'
    AND cp.review_status = 'pending_review'
    AND cp.media_generation_authorized = FALSE
    AND cp.automatic_dispatch_authorized = FALSE
    AND cp.publication_authorized = FALSE

    AND cp.plan_payload->'source_evidence'
        = c.script_payload_snapshot->'source_evidence'

    AND cp.plan_payload->'claims'
        = c.script_payload_snapshot->'claims'

    AND cp.plan_payload->'reviewed_report_ids'
        = c.context_snapshot->'reviewed_report_ids'

    AND cp.scene_count = c.segment_count

    AND cp.plan_payload @> '{
        "agent_code": "AGT-05",
        "human_review_required": true,
        "visual_review_completed": false,
        "publication_authorized": false
    }'::JSONB

    AND p.dispatch_status = 'not_dispatched'

    AND p.plan_payload->'tasks'->4 @> '{
        "agent_code": "AGT-06",
        "sequence": 5,
        "depends_on": ["AGT-05"],
        "requires_research_approval": true,
        "requires_fact_check_approval": true,
        "task_status": "not_dispatched"
    }'::JSONB;

CREATE TABLE public.seo_agent_runs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    script_approval_id UUID NOT NULL
        REFERENCES public.script_approval_decisions(id)
        ON DELETE RESTRICT,

    supervisor_plan_id UUID NOT NULL
        REFERENCES public.supervisor_agent_plans(id)
        ON DELETE RESTRICT,

    creative_agent_plan_id UUID NOT NULL
        REFERENCES public.creative_agent_plans(id)
        ON DELETE RESTRICT,

    context_snapshot JSONB NOT NULL
        CHECK (jsonb_typeof(context_snapshot) = 'object'),

    description_source_ref TEXT NOT NULL
        CHECK (length(btrim(description_source_ref)) > 0),

    n8n_execution_id TEXT NOT NULL UNIQUE
        CHECK (length(btrim(n8n_execution_id)) > 0),

    provider TEXT NOT NULL
        CHECK (provider = 'groq'),

    model_id TEXT NOT NULL
        CHECK (
            model_id IN (
                'openai/gpt-oss-120b',
                'openai/gpt-oss-20b'
            )
        ),

    prompt_version TEXT NOT NULL
        DEFAULT 'seo_agent_v1'
        CHECK (prompt_version = 'seo_agent_v1'),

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
            AND total_tokens = prompt_tokens + completion_tokens
        )
    ),

    CHECK (
        (
            status = 'running'
            AND completed_at IS NULL
            AND failed_at IS NULL
        )
        OR (
            status = 'completed'
            AND completed_at IS NOT NULL
            AND failed_at IS NULL
            AND response_id IS NOT NULL
            AND length(btrim(response_id)) > 0
            AND prompt_tokens IS NOT NULL
            AND completion_tokens IS NOT NULL
            AND total_tokens IS NOT NULL
        )
        OR (
            status = 'failed'
            AND completed_at IS NULL
            AND failed_at IS NOT NULL
            AND failed_stage IS NOT NULL
        )
    )
);

CREATE INDEX idx_seo_agent_runs_creative_plan
ON public.seo_agent_runs(
    creative_agent_plan_id,
    created_at DESC
);

CREATE TABLE public.seo_agent_metadata (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    seo_agent_run_id UUID NOT NULL UNIQUE
        REFERENCES public.seo_agent_runs(id)
        ON DELETE RESTRICT,

    metadata_version TEXT NOT NULL
        DEFAULT 'seo_agent_v1'
        CHECK (metadata_version = 'seo_agent_v1'),

    planning_scope TEXT NOT NULL
        DEFAULT 'seo_planning_only'
        CHECK (planning_scope = 'seo_planning_only'),

    metadata_payload JSONB NOT NULL
        CHECK (jsonb_typeof(metadata_payload) = 'object'),

    title TEXT NOT NULL
        CHECK (char_length(btrim(title)) BETWEEN 1 AND 100),

    description TEXT NOT NULL
        CHECK (char_length(btrim(description)) BETWEEN 1 AND 150),

    tag_count INTEGER NOT NULL
        CHECK (tag_count BETWEEN 10 AND 12),

    review_status TEXT NOT NULL DEFAULT 'pending_review'
        CHECK (review_status = 'pending_review'),

    media_generation_authorized BOOLEAN NOT NULL DEFAULT FALSE
        CHECK (media_generation_authorized = FALSE),

    automatic_dispatch_authorized BOOLEAN NOT NULL DEFAULT FALSE
        CHECK (automatic_dispatch_authorized = FALSE),

    publication_authorized BOOLEAN NOT NULL DEFAULT FALSE
        CHECK (publication_authorized = FALSE),

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CHECK (
        metadata_payload @> '{
            "agent_code": "AGT-06",
            "metadata_version": "seo_agent_v1",
            "metadata_status": "unverified_draft",
            "planning_scope": "seo_planning_only",
            "review_status": "pending_review",
            "human_review_required": true,
            "creative_plan_approved": false,
            "seo_metrics_verified": false,
            "independent_source_verification": false,
            "media_generation_authorized": false,
            "automatic_dispatch_authorized": false,
            "publication_authorized": false
        }'::JSONB
    ),

    CHECK (
        metadata_payload->>'title'
            IS NOT DISTINCT FROM title
        AND metadata_payload->>'description'
            IS NOT DISTINCT FROM description
    ),

    CHECK (
        CASE
            WHEN jsonb_typeof(metadata_payload->'tags') = 'array'
            THEN jsonb_array_length(metadata_payload->'tags') = tag_count
            ELSE FALSE
        END
    )
);

CREATE INDEX idx_seo_agent_metadata_review
ON public.seo_agent_metadata(
    review_status,
    created_at DESC
);


CREATE FUNCTION public.validate_seo_agent_run()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN

        IF NEW.status <> 'running' THEN
            RAISE EXCEPTION
                'SEO run must start in running state';
        END IF;

    ELSE

        IF OLD.status <> 'running'
            OR NEW.status NOT IN ('completed', 'failed')
        THEN
            RAISE EXCEPTION
                'Invalid SEO run status transition';
        END IF;

        IF ROW(
            NEW.script_approval_id,
            NEW.supervisor_plan_id,
            NEW.creative_agent_plan_id,
            NEW.context_snapshot,
            NEW.description_source_ref,
            NEW.n8n_execution_id,
            NEW.provider,
            NEW.model_id,
            NEW.prompt_version
        ) IS DISTINCT FROM ROW(
            OLD.script_approval_id,
            OLD.supervisor_plan_id,
            OLD.creative_agent_plan_id,
            OLD.context_snapshot,
            OLD.description_source_ref,
            OLD.n8n_execution_id,
            OLD.provider,
            OLD.model_id,
            OLD.prompt_version
        ) THEN
            RAISE EXCEPTION
                'SEO run identity or snapshot cannot change';
        END IF;

    END IF;

    IF NEW.status <> 'failed'
        AND NOT EXISTS (
            SELECT 1
            FROM public.seo_agent_eligible_context c
            WHERE c.script_approval_id = NEW.script_approval_id
                AND c.supervisor_plan_id = NEW.supervisor_plan_id
                AND c.creative_agent_plan_id = NEW.creative_agent_plan_id
                AND c.context_snapshot = NEW.context_snapshot

                AND c.assigned_task->'source_refs'
                    ? NEW.description_source_ref

                AND EXISTS (
                    SELECT 1
                    FROM jsonb_array_elements(
                        c.script_payload_snapshot->'source_evidence'
                    ) AS e(source)
                    WHERE e.source->>'source_ref'
                        = NEW.description_source_ref
                        AND length(btrim(e.source->>'source_url')) > 0
                )
        )
    THEN
        RAISE EXCEPTION
            'SEO approval, dependency or source mismatch';
    END IF;

    IF NEW.status = 'completed'
        AND NOT EXISTS (
            SELECT 1
            FROM public.seo_agent_metadata m
            WHERE m.seo_agent_run_id = NEW.id
                AND m.review_status = 'pending_review'
                AND m.media_generation_authorized = FALSE
                AND m.automatic_dispatch_authorized = FALSE
                AND m.publication_authorized = FALSE
        )
    THEN
        RAISE EXCEPTION
            'Validated SEO metadata required before completion';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validate_seo_agent_run
BEFORE INSERT OR UPDATE
ON public.seo_agent_runs
FOR EACH ROW
EXECUTE FUNCTION public.validate_seo_agent_run();


CREATE FUNCTION public.validate_seo_agent_metadata()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
DECLARE
    ctx JSONB;
    script_snapshot JSONB;
    selected_ref TEXT;
    selected_url TEXT;
    payload JSONB := NEW.metadata_payload;
    distinct_tags INTEGER;
BEGIN
    SELECT
        r.context_snapshot,
        r.description_source_ref
    INTO
        ctx,
        selected_ref
    FROM public.seo_agent_runs r
    JOIN public.seo_agent_eligible_context c
        ON c.script_approval_id = r.script_approval_id
        AND c.supervisor_plan_id = r.supervisor_plan_id
        AND c.creative_agent_plan_id = r.creative_agent_plan_id
        AND c.context_snapshot = r.context_snapshot
    WHERE r.id = NEW.seo_agent_run_id
        AND r.status = 'running';

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Eligible running SEO context not found';
    END IF;

    script_snapshot := ctx->'script_payload_snapshot';

    IF payload->>'seo_agent_run_id'
        IS DISTINCT FROM NEW.seo_agent_run_id::TEXT
    THEN
        RAISE EXCEPTION 'SEO run linkage mismatch';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM unnest(ARRAY[
            'channel_profile_id',
            'script_approval_id',
            'scriptwriter_script_id',
            'script_revision_id',
            'script_version_number',
            'fact_check_review_id',
            'supervisor_plan_id',
            'creative_agent_run_id',
            'creative_agent_plan_id',
            'reviewed_report_ids',
            'creative_review_status',
            'assigned_task'
        ]) AS k(key_name)
        WHERE payload->k.key_name
            IS DISTINCT FROM ctx->k.key_name
    ) THEN
        RAISE EXCEPTION 'SEO metadata lineage mismatch';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM unnest(ARRAY[
            'source_evidence',
            'topic',
            'audience',
            'script_title'
        ]) AS k(key_name)
        WHERE payload->k.key_name
            IS DISTINCT FROM script_snapshot->k.key_name
    ) THEN
        RAISE EXCEPTION
            'SEO metadata changed approved research context';
    END IF;

    SELECT e.source->>'source_url'
    INTO selected_url
    FROM jsonb_array_elements(
        script_snapshot->'source_evidence'
    ) AS e(source)
    WHERE e.source->>'source_ref' = selected_ref;

    IF selected_url IS NULL
        OR payload->>'description_source_ref'
            IS DISTINCT FROM selected_ref
        OR payload->>'description_source_url'
            IS DISTINCT FROM selected_url
        OR length(btrim(COALESCE(
            payload->>'description_summary', ''
        ))) = 0
        OR NEW.description IS DISTINCT FROM (
            payload->>'description_summary'
            || ' Source: '
            || selected_url
        )
    THEN
        RAISE EXCEPTION
            'SEO description citation mismatch';
    END IF;

    IF length(btrim(COALESCE(
        payload->>'primary_keyword', ''
    ))) = 0

        OR strpos(
            lower(NEW.title),
            lower(btrim(payload->>'primary_keyword'))
        ) = 0
    THEN
        RAISE EXCEPTION
            'Primary keyword missing from title';
    END IF;

    IF jsonb_typeof(payload->'tags')
        IS DISTINCT FROM 'array'
    THEN
        RAISE EXCEPTION 'Invalid SEO tags array';
    END IF;

    IF jsonb_array_length(payload->'tags')
        <> NEW.tag_count
    THEN
        RAISE EXCEPTION 'SEO tag count mismatch';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM jsonb_array_elements(payload->'tags') AS t(tag)
        WHERE jsonb_typeof(t.tag) <> 'string'
            OR length(btrim(t.tag #>> '{}')) = 0
    ) THEN
        RAISE EXCEPTION 'Invalid SEO tag value';
    END IF;

    SELECT COUNT(DISTINCT lower(btrim(t.tag)))
    INTO distinct_tags
    FROM jsonb_array_elements_text(
        payload->'tags'
    ) AS t(tag);

    IF distinct_tags <> NEW.tag_count THEN
        RAISE EXCEPTION 'Duplicate SEO tags';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validate_seo_agent_metadata
BEFORE INSERT
ON public.seo_agent_metadata
FOR EACH ROW
EXECUTE FUNCTION public.validate_seo_agent_metadata();

REVOKE ALL
ON public.seo_agent_eligible_context,
   public.seo_agent_runs,
   public.seo_agent_metadata
FROM PUBLIC;

REVOKE EXECUTE
ON FUNCTION public.validate_seo_agent_run(),
   public.validate_seo_agent_metadata()
FROM PUBLIC;

COMMIT;
