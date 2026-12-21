BEGIN;

CREATE VIEW public.media_storyboard_eligible_context
WITH (security_invoker = true)
AS

WITH eligible AS (

    SELECT
        e.channel_profile_id,
        e.script_approval_id,
        e.scriptwriter_script_id,
        e.script_revision_id,
        e.script_version_number,
        e.fact_check_review_id,
        e.supervisor_plan_id,
        e.script_title,
        e.estimated_duration_seconds,
        e.segment_count AS scene_count,

        r.id AS creative_agent_run_id,
        r.context_snapshot AS creative_context_snapshot,

        p.id AS creative_agent_plan_id,
        p.plan_payload AS creative_plan_snapshot,
        p.asset_requirement_count,

        e.script_payload_snapshot,

        jsonb_array_length(
            p.plan_payload->'review_warnings'
        ) AS review_warning_count

    FROM public.creative_agent_eligible_context e

    JOIN public.creative_agent_runs r
        ON r.script_approval_id = e.script_approval_id

        AND r.supervisor_plan_id =
            e.supervisor_plan_id

        AND r.context_snapshot =
            e.context_snapshot

    JOIN public.creative_agent_plans p
        ON p.creative_agent_run_id = r.id

    WHERE e.fact_check_approved = TRUE

        AND e.script_approved = TRUE
        AND e.creative_planning_authorized = TRUE
        AND e.automatic_dispatch_authorized = FALSE
        AND e.publication_authorized = FALSE
        AND e.content_format = 'shorts'

        AND r.status = 'completed'
        AND r.completed_at IS NOT NULL

        AND p.plan_version = 'creative_agent_v1'
        AND p.planning_scope = 'creative_planning_only'
        AND p.review_status = 'pending_review'

        AND p.media_generation_authorized = FALSE
        AND p.automatic_dispatch_authorized = FALSE
        AND p.publication_authorized = FALSE

        AND p.plan_payload @> jsonb_build_object(
            'creative_agent_run_id', r.id,
            'channel_profile_id', e.channel_profile_id,
            'script_approval_id', e.script_approval_id,
            'scriptwriter_script_id', e.scriptwriter_script_id,
            'script_revision_id', e.script_revision_id,
            'script_version_number', e.script_version_number,
            'fact_check_review_id', e.fact_check_review_id,
            'supervisor_plan_id', e.supervisor_plan_id,
            'reviewed_report_ids', e.reviewed_report_ids,
            'script_title', e.script_title,
            'content_format', 'shorts',
            'aspect_ratio', '9:16',
            'estimated_duration_seconds',
                e.estimated_duration_seconds
        )

        AND p.plan_payload @> '{
            "human_review_required": true,
            "visual_review_completed": false,
            "actual_audio_timing_verified": false,
            "asset_licensing_verified": false,
            "independent_source_verification": false,
            "media_generation_authorized": false,
            "automatic_dispatch_authorized": false,
            "publication_authorized": false
        }'::JSONB

        AND p.plan_payload->'source_evidence' =
            e.script_payload_snapshot->'source_evidence'

        AND p.plan_payload->'claims' =
            e.script_payload_snapshot->'claims'

        AND p.plan_payload->'topic' =
            e.script_payload_snapshot->'topic'

        AND p.plan_payload->'audience' =
            e.script_payload_snapshot->'audience'

        AND p.scene_count = e.segment_count

        AND jsonb_array_length(
            p.plan_payload->'scenes'
        ) = p.scene_count

        AND jsonb_array_length(
            e.script_payload_snapshot->'segments'
        ) = p.scene_count

        AND jsonb_typeof(
            p.plan_payload->'review_warnings'
        ) = 'array'

        AND NOT EXISTS (

            SELECT 1

            FROM jsonb_array_elements(
                p.plan_payload->'scenes'
            ) WITH ORDINALITY AS sc(scene, pos)

            JOIN jsonb_array_elements(
                e.script_payload_snapshot->'segments'
            ) WITH ORDINALITY AS sg(segment, pos)

                ON sc.pos = sg.pos

            WHERE sc.scene->>'scene_id'
                IS DISTINCT FROM
                'SCN-' || lpad(sc.pos::TEXT, 2, '0')

                OR sc.scene->>'visual_review_status'
                    IS DISTINCT FROM 'pending_review'

                OR EXISTS (
                    SELECT 1
                    FROM jsonb_object_keys(
                        sg.segment
                    ) AS k(key_name)

                    WHERE sc.scene->k.key_name
                        IS DISTINCT FROM
                        sg.segment->k.key_name
                )

                OR jsonb_array_length(
                    sc.scene->'asset_requirements'
                ) NOT BETWEEN 1 AND 3
        )

        AND NOT EXISTS (

            SELECT 1

            FROM jsonb_array_elements(
                p.plan_payload->'scenes'
            ) AS sc(scene)

            CROSS JOIN LATERAL jsonb_array_elements(
                sc.scene->'asset_requirements'
            ) WITH ORDINALITY AS a(asset, pos)

            WHERE a.asset->>'asset_id'
                IS DISTINCT FROM
                (
                    sc.scene->>'scene_id'
                    || '-A'
                    || lpad(a.pos::TEXT, 2, '0')
                )

                OR NOT (
                    a.asset @> '{
                        "licensing_status": "pending_verification",
                        "asset_status": "planned_not_generated"
                    }'::JSONB
                )
        )
),

manifest AS (

    SELECT
        e.*,

        e.creative_plan_snapshot ||

        jsonb_build_object(
            'workflow_code', 'MED-01',
            'storyboard_version', 'storyboard_v1',
            'planning_scope', 'storyboard_draft_only',
            'creative_agent_plan_id', e.creative_agent_plan_id,
            'timeline_duration_ms',
                e.estimated_duration_seconds * 1000,
            'review_warning_count', e.review_warning_count,
            'scenes', timeline.scenes,
            'asset_manifest', assets.asset_manifest,
            'storyboard_approved', FALSE,
            'rendering_authorized', FALSE
        ) AS storyboard_payload

    FROM eligible e

    CROSS JOIN LATERAL (

        SELECT jsonb_agg(

            sc.scene || jsonb_build_object(

                'start_ms',
                    (sc.scene->>'start_second')::INTEGER * 1000,

                'end_ms',
                    (sc.scene->>'end_second')::INTEGER * 1000,

                'duration_ms',
                    (sc.scene->>'duration_seconds')::INTEGER * 1000

            )

            ORDER BY sc.pos

        ) AS scenes

        FROM jsonb_array_elements(
            e.creative_plan_snapshot->'scenes'
        ) WITH ORDINALITY AS sc(scene, pos)

    ) timeline

    CROSS JOIN LATERAL (

        SELECT
            COUNT(*)::INTEGER AS asset_count,

            jsonb_agg(

                a.asset || jsonb_build_object(
                    'scene_id', sc.scene->>'scene_id',
                    'segment_id', sc.scene->>'segment_id'
                )

                ORDER BY sc.pos, a.pos

            ) AS asset_manifest

        FROM jsonb_array_elements(
            e.creative_plan_snapshot->'scenes'
        ) WITH ORDINALITY AS sc(scene, pos)

        CROSS JOIN LATERAL jsonb_array_elements(
            sc.scene->'asset_requirements'
        ) WITH ORDINALITY AS a(asset, pos)

    ) assets

    WHERE assets.asset_count =
        e.asset_requirement_count
)

SELECT
    m.*,

    jsonb_build_object(

        'creative_context_snapshot',
            m.creative_context_snapshot,

        'creative_plan_snapshot',
            m.creative_plan_snapshot,

        'storyboard_payload',
            m.storyboard_payload

    ) AS context_snapshot

FROM manifest m;

CREATE TABLE public.media_storyboard_runs (

    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    script_approval_id UUID NOT NULL
        REFERENCES public.script_approval_decisions(id)
        ON DELETE RESTRICT,

    creative_agent_plan_id UUID NOT NULL
        REFERENCES public.creative_agent_plans(id)
        ON DELETE RESTRICT,

    context_snapshot JSONB NOT NULL
        CHECK (jsonb_typeof(context_snapshot) = 'object'),

    n8n_execution_id TEXT NOT NULL UNIQUE
        CHECK (length(btrim(n8n_execution_id)) > 0),

    storyboard_version TEXT NOT NULL
        DEFAULT 'storyboard_v1'
        CHECK (storyboard_version = 'storyboard_v1'),

    status TEXT NOT NULL DEFAULT 'running'
        CHECK (status IN ('running', 'completed', 'failed')),

    failed_stage TEXT,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMPTZ,
    failed_at TIMESTAMPTZ,

    CHECK (
        (
            status = 'running'
            AND completed_at IS NULL
            AND failed_at IS NULL
            AND failed_stage IS NULL
        )
        OR
        (
            status = 'completed'
            AND completed_at IS NOT NULL
            AND failed_at IS NULL
            AND failed_stage IS NULL
        )
        OR
        (
            status = 'failed'
            AND completed_at IS NULL
            AND failed_at IS NOT NULL
            AND failed_stage IS NOT NULL
            AND length(btrim(failed_stage)) > 0
        )
    )
);

CREATE INDEX idx_media_storyboard_runs_plan_created
ON public.media_storyboard_runs (
    creative_agent_plan_id,
    created_at DESC
);


CREATE TABLE public.media_storyboards (

    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    storyboard_run_id UUID NOT NULL UNIQUE
        REFERENCES public.media_storyboard_runs(id)
        ON DELETE RESTRICT,

    creative_agent_plan_id UUID NOT NULL
        REFERENCES public.creative_agent_plans(id)
        ON DELETE RESTRICT,

    storyboard_version TEXT NOT NULL
        DEFAULT 'storyboard_v1'
        CHECK (storyboard_version = 'storyboard_v1'),

    storyboard_payload JSONB NOT NULL,

    scene_count INTEGER NOT NULL
        CHECK (scene_count BETWEEN 1 AND 100),

    asset_requirement_count INTEGER NOT NULL
        CHECK (
            asset_requirement_count BETWEEN 1 AND 1000
        ),

    review_warning_count INTEGER NOT NULL
        CHECK (review_warning_count >= 0),

    review_status TEXT NOT NULL DEFAULT 'pending_review'
        CHECK (review_status = 'pending_review'),

    storyboard_approved BOOLEAN NOT NULL DEFAULT FALSE
        CHECK (storyboard_approved = FALSE),

    media_generation_authorized BOOLEAN NOT NULL DEFAULT FALSE
        CHECK (media_generation_authorized = FALSE),

    rendering_authorized BOOLEAN NOT NULL DEFAULT FALSE
        CHECK (rendering_authorized = FALSE),

    automatic_dispatch_authorized BOOLEAN NOT NULL DEFAULT FALSE
        CHECK (automatic_dispatch_authorized = FALSE),

    publication_authorized BOOLEAN NOT NULL DEFAULT FALSE
        CHECK (publication_authorized = FALSE),

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CHECK (
        jsonb_typeof(storyboard_payload) = 'object'

        AND storyboard_payload @> '{
            "workflow_code": "MED-01",
            "storyboard_version": "storyboard_v1",
            "planning_scope": "storyboard_draft_only",
            "review_status": "pending_review",
            "human_review_required": true,
            "storyboard_approved": false,
            "media_generation_authorized": false,
            "rendering_authorized": false,
            "automatic_dispatch_authorized": false,
            "publication_authorized": false
        }'::JSONB
    ),

    CHECK (
        jsonb_typeof(storyboard_payload->'scenes')
            IS NOT DISTINCT FROM 'array'

        AND jsonb_array_length(
            storyboard_payload->'scenes'
        ) = scene_count
    ),

    CHECK (
        jsonb_typeof(storyboard_payload->'asset_manifest')
            IS NOT DISTINCT FROM 'array'

        AND jsonb_array_length(
            storyboard_payload->'asset_manifest'
        ) = asset_requirement_count
    ),

    CHECK (
        jsonb_typeof(storyboard_payload->'review_warnings')
            IS NOT DISTINCT FROM 'array'

        AND jsonb_array_length(
            storyboard_payload->'review_warnings'
        ) = review_warning_count
    )
);

CREATE INDEX idx_media_storyboards_plan_created
ON public.media_storyboards (
    creative_agent_plan_id,
    created_at DESC
);


CREATE FUNCTION public.validate_media_storyboard_run()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
BEGIN

    IF TG_OP = 'INSERT' THEN

        IF NEW.status <> 'running' THEN
            RAISE EXCEPTION
                'New storyboard run must start in running state';
        END IF;

    ELSE

        IF OLD.status <> 'running'
            OR NEW.status NOT IN ('completed', 'failed')
        THEN
            RAISE EXCEPTION
                'Invalid storyboard run status transition';
        END IF;

        IF ROW(
            NEW.id,
            NEW.script_approval_id,
            NEW.creative_agent_plan_id,
            NEW.context_snapshot,
            NEW.n8n_execution_id,
            NEW.storyboard_version,
            NEW.created_at
        ) IS DISTINCT FROM ROW(
            OLD.id,
            OLD.script_approval_id,
            OLD.creative_agent_plan_id,
            OLD.context_snapshot,
            OLD.n8n_execution_id,
            OLD.storyboard_version,
            OLD.created_at
        ) THEN

            RAISE EXCEPTION
                'Storyboard run identity or snapshot cannot change';

        END IF;

    END IF;

    IF NEW.status <> 'failed'

        AND NOT EXISTS (

            SELECT 1

            FROM public.media_storyboard_eligible_context e

            WHERE e.creative_agent_plan_id =
                  NEW.creative_agent_plan_id

                AND e.script_approval_id =
                    NEW.script_approval_id

                AND e.context_snapshot =
                    NEW.context_snapshot
        )

    THEN

        RAISE EXCEPTION
            'Storyboard eligibility or context snapshot mismatch';

    END IF;

    IF NEW.status = 'completed'

        AND NOT EXISTS (

            SELECT 1

            FROM public.media_storyboards s

            WHERE s.storyboard_run_id = NEW.id

                AND s.creative_agent_plan_id =
                    NEW.creative_agent_plan_id

                AND s.storyboard_version =
                    NEW.storyboard_version

                AND s.storyboard_payload =
                    NEW.context_snapshot->'storyboard_payload'

                AND s.review_status = 'pending_review'

                AND s.storyboard_approved = FALSE
                AND s.media_generation_authorized = FALSE
                AND s.rendering_authorized = FALSE
                AND s.automatic_dispatch_authorized = FALSE
                AND s.publication_authorized = FALSE
        )

    THEN

        RAISE EXCEPTION
            'Verified storyboard required before completion';

    END IF;

    RETURN NEW;

END;
$$;

CREATE TRIGGER trg_validate_media_storyboard_run
BEFORE INSERT OR UPDATE
ON public.media_storyboard_runs
FOR EACH ROW
EXECUTE FUNCTION public.validate_media_storyboard_run();


CREATE FUNCTION public.validate_media_storyboard()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
DECLARE
    expected_payload JSONB;
    expected_scenes INTEGER;
    expected_assets INTEGER;
    expected_warnings INTEGER;

BEGIN

    SELECT
        e.storyboard_payload,
        e.scene_count,
        e.asset_requirement_count,
        e.review_warning_count

    INTO
        expected_payload,
        expected_scenes,
        expected_assets,
        expected_warnings

    FROM public.media_storyboard_runs r

    JOIN public.media_storyboard_eligible_context e

        ON e.creative_agent_plan_id =
            r.creative_agent_plan_id

        AND e.script_approval_id =
            r.script_approval_id

        AND e.context_snapshot =
            r.context_snapshot

    WHERE r.id = NEW.storyboard_run_id

        AND r.creative_agent_plan_id =
            NEW.creative_agent_plan_id

        AND r.storyboard_version =
            NEW.storyboard_version

        AND r.status = 'running';

    IF NOT FOUND THEN

        RAISE EXCEPTION
            'Eligible running storyboard context not found';

    END IF;

    IF NEW.storyboard_payload
            IS DISTINCT FROM expected_payload

        OR NEW.scene_count
            IS DISTINCT FROM expected_scenes

        OR NEW.asset_requirement_count
            IS DISTINCT FROM expected_assets

        OR NEW.review_warning_count
            IS DISTINCT FROM expected_warnings

    THEN

        RAISE EXCEPTION
            'Storyboard payload or count mismatch';

    END IF;

    RETURN NEW;

END;
$$;

CREATE TRIGGER trg_validate_media_storyboard
BEFORE INSERT
ON public.media_storyboards
FOR EACH ROW
EXECUTE FUNCTION public.validate_media_storyboard();


REVOKE ALL

ON public.media_storyboard_eligible_context,
   public.media_storyboard_runs,
   public.media_storyboards

FROM PUBLIC;


REVOKE EXECUTE

ON FUNCTION public.validate_media_storyboard_run(),
            public.validate_media_storyboard()

FROM PUBLIC;


COMMIT;
