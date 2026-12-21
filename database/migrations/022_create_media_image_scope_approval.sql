BEGIN;

CREATE VIEW public.media_image_scope_candidates
WITH (security_invoker = true)
AS
SELECT
    s.id AS storyboard_id,
    r.id AS storyboard_run_id,
    e.channel_profile_id,
    e.script_approval_id,
    e.creative_agent_plan_id,
    e.scriptwriter_script_id,
    e.script_revision_id,
    e.script_version_number,
    e.fact_check_review_id,
    e.supervisor_plan_id,
    e.script_title,
    s.storyboard_version,
    s.storyboard_payload,
    r.context_snapshot AS storyboard_context_snapshot,
    s.review_warning_count,
    (
        SELECT COUNT(*)::INTEGER
        FROM jsonb_array_elements(
            s.storyboard_payload->'asset_manifest'
        ) AS a(asset)
        WHERE a.asset->>'asset_type' = 'original_illustration'
            AND a.asset->>'asset_status' = 'planned_not_generated'
            AND a.asset->>'licensing_status' = 'pending_verification'
    ) AS eligible_image_asset_count
FROM public.media_storyboards s
JOIN public.media_storyboard_runs r
    ON r.id = s.storyboard_run_id
JOIN public.media_storyboard_eligible_context e
    ON e.script_approval_id = r.script_approval_id
    AND e.creative_agent_plan_id = r.creative_agent_plan_id
    AND e.context_snapshot = r.context_snapshot
WHERE r.status = 'completed'
    AND s.creative_agent_plan_id = r.creative_agent_plan_id
    AND s.storyboard_version = r.storyboard_version
    AND s.storyboard_payload = e.storyboard_payload
    AND s.review_status = 'pending_review'
    AND s.storyboard_approved = FALSE
    AND s.media_generation_authorized = FALSE
    AND s.rendering_authorized = FALSE
    AND s.automatic_dispatch_authorized = FALSE
    AND s.publication_authorized = FALSE;


CREATE TABLE public.media_image_scope_approvals (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    storyboard_id UUID NOT NULL UNIQUE
        REFERENCES public.media_storyboards(id)
        ON DELETE RESTRICT,

    storyboard_payload_snapshot JSONB NOT NULL
        CHECK (
            jsonb_typeof(storyboard_payload_snapshot) = 'object'
        ),

    storyboard_context_snapshot JSONB NOT NULL
        CHECK (
            jsonb_typeof(storyboard_context_snapshot) = 'object'
        ),

    reviewer_identifier TEXT NOT NULL
        CHECK (length(btrim(reviewer_identifier)) > 0),

    decision TEXT NOT NULL DEFAULT 'approved'
        CHECK (decision = 'approved'),

    approval_version TEXT NOT NULL
        DEFAULT 'image_scope_approval_v1'
        CHECK (approval_version = 'image_scope_approval_v1'),

    approval_scope TEXT NOT NULL
        DEFAULT 'original_static_image_draft_preparation_only'
        CHECK (
            approval_scope =
                'original_static_image_draft_preparation_only'
        ),

    approved_asset_scope JSONB NOT NULL
        CHECK (
            jsonb_typeof(approved_asset_scope) = 'array'
            AND jsonb_array_length(approved_asset_scope) > 0
        ),

    warning_resolution_plan JSONB NOT NULL
        CHECK (
            jsonb_typeof(warning_resolution_plan) = 'array'
        ),

    review_notes TEXT NOT NULL
        CHECK (length(btrim(review_notes)) > 0),

    provider_selection_approved BOOLEAN NOT NULL
        DEFAULT FALSE CHECK (NOT provider_selection_approved),

    paid_usage_authorized BOOLEAN NOT NULL
        DEFAULT FALSE CHECK (NOT paid_usage_authorized),

    image_generation_authorized BOOLEAN NOT NULL
        DEFAULT FALSE CHECK (NOT image_generation_authorized),

    media_generation_authorized BOOLEAN NOT NULL
        DEFAULT FALSE CHECK (NOT media_generation_authorized),

    rendering_authorized BOOLEAN NOT NULL
        DEFAULT FALSE CHECK (NOT rendering_authorized),

    automatic_dispatch_authorized BOOLEAN NOT NULL
        DEFAULT FALSE CHECK (NOT automatic_dispatch_authorized),

    publication_authorized BOOLEAN NOT NULL
        DEFAULT FALSE CHECK (NOT publication_authorized),

    approved_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);


CREATE FUNCTION public.validate_media_image_scope_approval()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
DECLARE
    candidate RECORD;
    item JSONB;
    selected_count INTEGER;
    unique_count INTEGER;

BEGIN
    IF TG_OP <> 'INSERT' THEN
        RAISE EXCEPTION
            'Human image scope approvals are immutable';
    END IF;

    SELECT *
    INTO STRICT candidate
    FROM public.media_image_scope_candidates
    WHERE storyboard_id = NEW.storyboard_id;

    IF NEW.storyboard_payload_snapshot
            IS DISTINCT FROM candidate.storyboard_payload
        OR NEW.storyboard_context_snapshot
            IS DISTINCT FROM candidate.storyboard_context_snapshot
    THEN
        RAISE EXCEPTION
            'Image scope storyboard snapshot mismatch';
    END IF;

    selected_count :=
        jsonb_array_length(NEW.approved_asset_scope);

    IF selected_count < 1
        OR selected_count > candidate.eligible_image_asset_count
    THEN
        RAISE EXCEPTION
            'Invalid approved image asset count';
    END IF;

    SELECT COUNT(DISTINCT a.asset->>'asset_id')
    INTO unique_count
    FROM jsonb_array_elements(
        NEW.approved_asset_scope
    ) AS a(asset);

    IF unique_count <> selected_count THEN
        RAISE EXCEPTION
            'Duplicate or missing image asset identifier';
    END IF;

    FOR item IN
        SELECT value
        FROM jsonb_array_elements(NEW.approved_asset_scope)
    LOOP
        IF jsonb_typeof(item) IS DISTINCT FROM 'object'
            OR jsonb_typeof(item->'asset_id')
                IS DISTINCT FROM 'string'
            OR jsonb_typeof(item->'draft_instructions')
                IS DISTINCT FROM 'string'
            OR length(btrim(
                COALESCE(item->>'draft_instructions', '')
            )) = 0
            OR NOT EXISTS (
                SELECT 1
                FROM jsonb_array_elements(
                    candidate.storyboard_payload->'asset_manifest'
                ) AS a(asset)
                WHERE a.asset->>'asset_id' = item->>'asset_id'
                    AND a.asset = item->'asset_snapshot'
                    AND a.asset->>'asset_type' = 'original_illustration'
                    AND a.asset->>'asset_status' = 'planned_not_generated'
                    AND a.asset->>'licensing_status' = 'pending_verification'
            )
        THEN
            RAISE EXCEPTION
                'Invalid approved image asset snapshot';
        END IF;
    END LOOP;

    IF jsonb_array_length(NEW.warning_resolution_plan)
        <> candidate.review_warning_count
    THEN
        RAISE EXCEPTION
            'All storyboard warnings must be preserved';
    END IF;

    SELECT COUNT(DISTINCT w.warning->>'warning_number')
    INTO unique_count
    FROM jsonb_array_elements(
        NEW.warning_resolution_plan
    ) AS w(warning);

    IF unique_count <> candidate.review_warning_count THEN
        RAISE EXCEPTION
            'Duplicate or missing warning disposition';
    END IF;

    FOR item IN
        SELECT value
        FROM jsonb_array_elements(NEW.warning_resolution_plan)
    LOOP
        IF jsonb_typeof(item) IS DISTINCT FROM 'object'
            OR jsonb_typeof(item->'warning_number')
                IS DISTINCT FROM 'number'
            OR jsonb_typeof(item->'resolution_action')
                IS DISTINCT FROM 'string'
            OR length(btrim(
                COALESCE(item->>'resolution_action', '')
            )) = 0
            OR COALESCE(item->>'status', '') NOT IN (
                'pending_resolution',
                'deferred_to_later_stage'
            )
            OR NOT EXISTS (
                SELECT 1
                FROM jsonb_array_elements(
                    candidate.storyboard_payload->'review_warnings'
                ) WITH ORDINALITY AS w(warning, ordinal)
                WHERE w.ordinal::TEXT = item->>'warning_number'
                    AND w.warning = item->'warning_snapshot'
            )
        THEN
            RAISE EXCEPTION
                'Invalid warning resolution plan';
        END IF;
    END LOOP;

    RETURN NEW;
END;
$$;


CREATE TRIGGER trg_validate_media_image_scope_approval
BEFORE INSERT OR UPDATE OR DELETE
ON public.media_image_scope_approvals
FOR EACH ROW
EXECUTE FUNCTION public.validate_media_image_scope_approval();


CREATE VIEW public.media_image_scope_approved_context
WITH (security_invoker = true)
AS
SELECT
    c.*,
    a.id AS image_scope_approval_id,
    a.reviewer_identifier,
    a.decision AS image_scope_decision,
    a.approval_version,
    a.approval_scope,
    a.approved_asset_scope,
    jsonb_array_length(a.approved_asset_scope)
        AS approved_image_asset_count,
    a.warning_resolution_plan,
    a.review_notes,
    a.approved_at,
    TRUE AS image_draft_scope_approved,
    a.provider_selection_approved,
    a.paid_usage_authorized,
    a.image_generation_authorized,
    a.media_generation_authorized,
    a.rendering_authorized,
    a.automatic_dispatch_authorized,
    a.publication_authorized
FROM public.media_image_scope_candidates c
JOIN public.media_image_scope_approvals a
    ON a.storyboard_id = c.storyboard_id
    AND a.storyboard_payload_snapshot = c.storyboard_payload
    AND a.storyboard_context_snapshot =
        c.storyboard_context_snapshot
WHERE a.decision = 'approved';


REVOKE ALL
ON public.media_image_scope_candidates,
   public.media_image_scope_approvals,
   public.media_image_scope_approved_context
FROM PUBLIC;

REVOKE EXECUTE
ON FUNCTION public.validate_media_image_scope_approval()
FROM PUBLIC;

COMMIT;
