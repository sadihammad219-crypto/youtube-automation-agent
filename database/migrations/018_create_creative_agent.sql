BEGIN;

CREATE VIEW public.creative_agent_eligible_context
WITH (security_invoker = true)
AS

WITH eligible AS (
    SELECT
        g.*,
        p.id AS supervisor_plan_id,
        p.plan_payload->'tasks'->3 AS assigned_task,
        a.review_notes AS script_approval_notes,
        a.fact_check_review_payload_snapshot

    FROM public.script_creative_approval_gate g

    JOIN public.script_approval_decisions a
        ON a.id = g.script_approval_id

    JOIN public.scriptwriter_agent_scripts s
        ON s.id = g.scriptwriter_script_id

    JOIN public.scriptwriter_agent_runs sw
        ON sw.id = s.scriptwriter_run_id

    JOIN public.research_agent_report_reviews rv
        ON rv.id = sw.research_review_id

    JOIN public.research_agent_reports rp
        ON rp.id = rv.research_agent_report_id

    JOIN public.research_agent_runs ra
        ON ra.id = rp.research_agent_run_id

    JOIN public.supervisor_agent_plans p
        ON p.id = ra.supervisor_plan_id

    JOIN public.supervisor_agent_runs sa
        ON sa.id = p.supervisor_run_id

    WHERE g.approval_version = 'script_approval_v1'

        AND g.approval_scope = 'creative_planning_only'

        AND g.script_approval_decision = 'approved'

        AND g.fact_check_approved = TRUE

        AND g.script_approved = TRUE

        AND g.creative_planning_authorized = TRUE

        AND g.automatic_dispatch_authorized = FALSE

        AND g.publication_authorized = FALSE

        AND g.content_format = 'shorts'

        AND g.script_payload_snapshot->>'supervisor_plan_id'
            = p.id::TEXT

        AND ra.status = 'completed'

        AND sa.status = 'completed'

        AND p.plan_version = 'supervisor_v1'

        AND p.dispatch_status = 'not_dispatched'

        AND p.plan_payload->>'execution_mode'
            = 'draft_plan_only'

        AND p.plan_payload->'publication_authorized'
            = 'false'::JSONB

        AND p.plan_payload->'tasks'->3->>'agent_code'
            = 'AGT-05'

        AND p.plan_payload->'tasks'->3->'sequence'
            = '4'::JSONB

        AND p.plan_payload->'tasks'->3->'depends_on'
            = '["AGT-04"]'::JSONB

        AND p.plan_payload->'tasks'->3->'requires_research_approval'
            = 'true'::JSONB

        AND p.plan_payload->'tasks'->3->'requires_fact_check_approval'
            = 'true'::JSONB

        AND p.plan_payload->'tasks'->3->>'task_status'
            = 'not_dispatched'
)

SELECT
    eligible.*,

    to_jsonb(eligible) - 'script_approved_at'
        AS context_snapshot

FROM eligible;


CREATE TABLE public.creative_agent_runs (

    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    script_approval_id UUID NOT NULL
        REFERENCES public.script_approval_decisions(id)
        ON DELETE RESTRICT,

    supervisor_plan_id UUID NOT NULL
        REFERENCES public.supervisor_agent_plans(id)
        ON DELETE RESTRICT,

    context_snapshot JSONB NOT NULL,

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
        DEFAULT 'creative_agent_v1'
        CHECK (prompt_version = 'creative_agent_v1'),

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
        jsonb_typeof(context_snapshot) = 'object'

        AND context_snapshot @> '{
            "approval_scope": "creative_planning_only",
            "fact_check_approved": true,
            "script_approved": true,
            "creative_planning_authorized": true,
            "automatic_dispatch_authorized": false,
            "publication_authorized": false
        }'::JSONB
    ),

    CHECK (
        total_tokens IS NULL
        OR (
            prompt_tokens IS NOT NULL
            AND completion_tokens IS NOT NULL
            AND total_tokens =
                prompt_tokens + completion_tokens
        )
    ),

    CHECK (
        (
            status = 'running'
            AND completed_at IS NULL
            AND failed_at IS NULL
        )
        OR
        (
            status = 'completed'
            AND completed_at IS NOT NULL
            AND failed_at IS NULL
            AND response_id IS NOT NULL
            AND length(btrim(response_id)) > 0
            AND prompt_tokens IS NOT NULL
            AND completion_tokens IS NOT NULL
            AND total_tokens IS NOT NULL
        )
        OR
        (
            status = 'failed'
            AND failed_at IS NOT NULL
            AND completed_at IS NULL
            AND failed_stage IS NOT NULL
        )
    )
);

CREATE INDEX idx_creative_agent_runs_approval_created

ON public.creative_agent_runs(
    script_approval_id,
    created_at DESC
);


CREATE TABLE public.creative_agent_plans (

    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    creative_agent_run_id UUID NOT NULL UNIQUE
        REFERENCES public.creative_agent_runs(id)
        ON DELETE RESTRICT,

    plan_version TEXT NOT NULL
        DEFAULT 'creative_agent_v1'
        CHECK (plan_version = 'creative_agent_v1'),

    planning_scope TEXT NOT NULL
        DEFAULT 'creative_planning_only'
        CHECK (planning_scope = 'creative_planning_only'),

    plan_payload JSONB NOT NULL,

    scene_count INTEGER NOT NULL
        CHECK (scene_count BETWEEN 1 AND 100),

    asset_requirement_count INTEGER NOT NULL
        CHECK (asset_requirement_count BETWEEN 1 AND 1000),

    review_status TEXT NOT NULL DEFAULT 'pending_review'
        CHECK (review_status = 'pending_review'),

    media_generation_authorized BOOLEAN NOT NULL
        DEFAULT FALSE
        CHECK (media_generation_authorized = FALSE),

    automatic_dispatch_authorized BOOLEAN NOT NULL
        DEFAULT FALSE
        CHECK (automatic_dispatch_authorized = FALSE),

    publication_authorized BOOLEAN NOT NULL
        DEFAULT FALSE
        CHECK (publication_authorized = FALSE),

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CHECK (
        jsonb_typeof(plan_payload) = 'object'

        AND plan_payload @> '{
            "agent_code": "AGT-05",
            "plan_version": "creative_agent_v1",
            "planning_scope": "creative_planning_only",
            "review_status": "pending_review",
            "media_generation_authorized": false,
            "automatic_dispatch_authorized": false,
            "publication_authorized": false
        }'::JSONB
    ),

    CHECK (
        CASE
            WHEN jsonb_typeof(plan_payload->'scenes') = 'array'
            THEN jsonb_array_length(plan_payload->'scenes')
                = scene_count
            ELSE FALSE
        END
    )
);

CREATE INDEX idx_creative_agent_plans_review_created

ON public.creative_agent_plans(
    review_status,
    created_at DESC
);


CREATE FUNCTION public.validate_creative_agent_run()
RETURNS TRIGGER

LANGUAGE plpgsql

SET search_path = pg_catalog, public

AS $$
BEGIN

    IF TG_OP = 'INSERT' THEN

        IF NEW.status <> 'running' THEN
            RAISE EXCEPTION
                'New creative run must start in running state';
        END IF;

    ELSE

        IF OLD.status <> 'running'
            OR NEW.status NOT IN ('completed', 'failed')
        THEN
            RAISE EXCEPTION
                'Invalid creative run status transition';
        END IF;

        IF ROW(
            NEW.script_approval_id,
            NEW.supervisor_plan_id,
            NEW.context_snapshot,
            NEW.n8n_execution_id,
            NEW.provider,
            NEW.model_id,
            NEW.prompt_version
        ) IS DISTINCT FROM ROW(
            OLD.script_approval_id,
            OLD.supervisor_plan_id,
            OLD.context_snapshot,
            OLD.n8n_execution_id,
            OLD.provider,
            OLD.model_id,
            OLD.prompt_version
        ) THEN

            RAISE EXCEPTION
                'Creative run identity or context cannot change';

        END IF;

    END IF;

    IF NEW.status <> 'failed'

        AND NOT EXISTS (
            SELECT 1

            FROM public.creative_agent_eligible_context c

            WHERE c.script_approval_id =
                NEW.script_approval_id

                AND c.supervisor_plan_id =
                    NEW.supervisor_plan_id

                AND c.context_snapshot =
                    NEW.context_snapshot
        )

    THEN

        RAISE EXCEPTION
            'Creative approval or context snapshot mismatch';

    END IF;

    IF NEW.status = 'completed'

        AND NOT EXISTS (
            SELECT 1

            FROM public.creative_agent_plans p

            WHERE p.creative_agent_run_id = NEW.id

                AND p.review_status = 'pending_review'

                AND p.media_generation_authorized = FALSE

                AND p.automatic_dispatch_authorized = FALSE

                AND p.publication_authorized = FALSE
        )

    THEN

        RAISE EXCEPTION
            'Verified creative plan required before completion';

    END IF;

    RETURN NEW;

END;
$$;


CREATE TRIGGER trg_validate_creative_agent_run

BEFORE INSERT OR UPDATE

ON public.creative_agent_runs

FOR EACH ROW

EXECUTE FUNCTION public.validate_creative_agent_run();


CREATE FUNCTION public.validate_creative_agent_plan()
RETURNS TRIGGER

LANGUAGE plpgsql

SET search_path = pg_catalog, public

AS $$
DECLARE

    ctx JSONB;
    script_snapshot JSONB;
    actual_assets INTEGER;

BEGIN

    SELECT r.context_snapshot
    INTO ctx

    FROM public.creative_agent_runs r

    JOIN public.creative_agent_eligible_context c
        ON c.script_approval_id = r.script_approval_id

        AND c.supervisor_plan_id = r.supervisor_plan_id

        AND c.context_snapshot = r.context_snapshot

    WHERE r.id = NEW.creative_agent_run_id

        AND r.status = 'running';

    IF NOT FOUND THEN

        RAISE EXCEPTION
            'Eligible running creative agent context not found';

    END IF;

    script_snapshot := ctx->'script_payload_snapshot';

    IF EXISTS (
        SELECT 1

        FROM unnest(ARRAY[
            'script_approval_id',
            'scriptwriter_script_id',
            'script_revision_id',
            'script_version_number',
            'fact_check_review_id',
            'supervisor_plan_id',
            'channel_profile_id',
            'reviewed_report_ids'
        ]) AS k(key_name)

        WHERE NEW.plan_payload->k.key_name
            IS DISTINCT FROM ctx->k.key_name
    ) THEN

        RAISE EXCEPTION
            'Creative plan lineage mismatch';

    END IF;

    IF NEW.plan_payload->'source_evidence'
        IS DISTINCT FROM script_snapshot->'source_evidence'

        OR NEW.plan_payload->'topic'
            IS DISTINCT FROM script_snapshot->'topic'

        OR NEW.plan_payload->'audience'
            IS DISTINCT FROM script_snapshot->'audience'

    THEN

        RAISE EXCEPTION
            'Creative plan changed approved source or topic context';

    END IF;

    IF NEW.scene_count <> (ctx->>'segment_count')::INTEGER

        OR jsonb_array_length(NEW.plan_payload->'scenes')
            <> NEW.scene_count

    THEN

        RAISE EXCEPTION
            'Creative scene count mismatch';

    END IF;

    IF EXISTS (

        SELECT 1

        FROM jsonb_array_elements(
            NEW.plan_payload->'scenes'
        ) WITH ORDINALITY AS sc(scene, position)

        JOIN jsonb_array_elements(
            script_snapshot->'segments'
        ) WITH ORDINALITY AS sg(segment, position)

            ON sg.position = sc.position

        CROSS JOIN unnest(ARRAY[
            'segment_id',
            'sequence',
            'segment_type',
            'start_second',
            'end_second',
            'duration_seconds',
            'narration',
            'on_screen_text',
            'claim_ids'
        ]) AS k(key_name)

        WHERE sc.scene->k.key_name
            IS DISTINCT FROM sg.segment->k.key_name

    ) THEN

        RAISE EXCEPTION
            'Creative plan modified approved script segment';

    END IF;

    IF EXISTS (
        SELECT 1
        FROM jsonb_array_elements(
            NEW.plan_payload->'scenes'
        ) AS s(scene)

        WHERE CASE
            WHEN jsonb_typeof(
                s.scene->'asset_requirements'
            ) = 'array'

            THEN jsonb_array_length(
                s.scene->'asset_requirements'
            ) = 0

            ELSE TRUE
        END
    ) THEN

        RAISE EXCEPTION
            'Missing scene asset requirements';

    END IF;

    SELECT COALESCE(
        SUM(
            jsonb_array_length(
                s.scene->'asset_requirements'
            )
        ),
        0
    )

    INTO actual_assets

    FROM jsonb_array_elements(
        NEW.plan_payload->'scenes'
    ) AS s(scene);

    IF actual_assets <> NEW.asset_requirement_count THEN

        RAISE EXCEPTION
            'Creative asset requirement count mismatch';

    END IF;

    RETURN NEW;

END;
$$;


CREATE TRIGGER trg_validate_creative_agent_plan

BEFORE INSERT

ON public.creative_agent_plans

FOR EACH ROW

EXECUTE FUNCTION public.validate_creative_agent_plan();


REVOKE ALL

ON public.creative_agent_eligible_context,
   public.creative_agent_runs,
   public.creative_agent_plans

FROM PUBLIC;


REVOKE EXECUTE

ON FUNCTION public.validate_creative_agent_run(),
   public.validate_creative_agent_plan()

FROM PUBLIC;

COMMIT;
