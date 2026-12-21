BEGIN;

CREATE VIEW public.media_image_generation_scope_candidates
WITH (security_invoker = true)
AS
SELECT
    c.image_scope_approval_id,
    c.storyboard_id,
    c.storyboard_run_id,
    c.channel_profile_id,
    c.script_approval_id,
    c.creative_agent_plan_id,
    c.scriptwriter_script_id,
    c.script_revision_id,
    c.script_version_number,
    c.fact_check_review_id,
    c.supervisor_plan_id,
    c.script_title,
    c.approved_asset_scope,
    c.approved_image_asset_count,
    c.warning_resolution_plan,
    jsonb_build_object(
        'image_scope_approval_id',
            c.image_scope_approval_id,
        'storyboard_id',
            c.storyboard_id,
        'storyboard_payload',
            c.storyboard_payload,
        'storyboard_context_snapshot',
            c.storyboard_context_snapshot,
        'approval_version',
            c.approval_version,
        'approval_scope',
            c.approval_scope,
        'reviewer_identifier',
            c.reviewer_identifier,
        'image_scope_decision',
            c.image_scope_decision,
        'approved_asset_scope',
            c.approved_asset_scope,
        'warning_resolution_plan',
            c.warning_resolution_plan,
        'review_notes',
            c.review_notes
    ) AS scope_context_snapshot
FROM public.media_image_scope_approved_context c
WHERE c.image_draft_scope_approved = TRUE
    AND c.image_scope_decision = 'approved'
    AND c.approved_image_asset_count BETWEEN 1 AND 4
    AND c.provider_selection_approved = FALSE
    AND c.image_generation_authorized = FALSE
    AND c.paid_usage_authorized = FALSE
    AND c.media_generation_authorized = FALSE
    AND c.rendering_authorized = FALSE
    AND c.automatic_dispatch_authorized = FALSE
    AND c.publication_authorized = FALSE;


CREATE TABLE public.media_image_generation_authorizations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    image_scope_approval_id UUID NOT NULL UNIQUE
        REFERENCES public.media_image_scope_approvals(id)
        ON DELETE RESTRICT,

    scope_context_snapshot JSONB NOT NULL
        CHECK (
            jsonb_typeof(scope_context_snapshot) = 'object'
        ),

    reviewer_identifier TEXT NOT NULL
        CHECK (length(btrim(reviewer_identifier)) > 0),

    authorization_version TEXT NOT NULL
        DEFAULT 'image_generation_authorization_v1'
        CHECK (
            authorization_version =
                'image_generation_authorization_v1'
        ),

    authorization_scope TEXT NOT NULL
        DEFAULT 'original_static_image_draft_generation_only'
        CHECK (
            authorization_scope =
                'original_static_image_draft_generation_only'
        ),

    provider TEXT NOT NULL
        CHECK (provider = 'cloudflare'),

    model_id TEXT NOT NULL
        CHECK (
            model_id =
                '@cf/black-forest-labs/flux-1-schnell'
        ),

    cloudflare_account_id TEXT NOT NULL
        CHECK (
            cloudflare_account_id ~ '^[0-9a-f]{32}$'
        ),

    provider_model_reference UUID NOT NULL,

    model_catalog_snapshot JSONB NOT NULL
        CHECK (
            jsonb_typeof(model_catalog_snapshot) = 'object'
            AND model_catalog_snapshot @> '{
                "provider": "cloudflare",
                "model_id": "@cf/black-forest-labs/flux-1-schnell",
                "model_task": "Text-to-Image",
                "verification_status": "passed",
                "connectivity_verified": true,
                "model_catalog_verified": true,
                "billing_plan_independently_verified": false,
                "provider_inference_verified": false,
                "image_generation_performed": false
            }'::JSONB
        ),

    billing_plan TEXT NOT NULL DEFAULT 'workers_free'
        CHECK (billing_plan = 'workers_free'),

    billing_plan_verification TEXT NOT NULL
        DEFAULT 'human_attested'
        CHECK (
            billing_plan_verification = 'human_attested'
        ),

    billing_plan_independently_verified BOOLEAN NOT NULL
        DEFAULT FALSE
        CHECK (NOT billing_plan_independently_verified),

    terms_url TEXT NOT NULL
        CHECK (
            terms_url = 'https://bfl.ai/legal/terms-of-service'
        ),

    model_license TEXT NOT NULL
        CHECK (model_license = 'Apache-2.0'),

    max_generation_requests INTEGER NOT NULL
        CHECK (max_generation_requests BETWEEN 1 AND 4),

    requests_per_asset INTEGER NOT NULL DEFAULT 1
        CHECK (requests_per_asset = 1),

    diffusion_steps INTEGER NOT NULL DEFAULT 4
        CHECK (diffusion_steps = 4),

    provider_selection_approved BOOLEAN NOT NULL
        DEFAULT TRUE
        CHECK (provider_selection_approved),

    image_generation_authorized BOOLEAN NOT NULL
        DEFAULT TRUE
        CHECK (image_generation_authorized),

    paid_usage_authorized BOOLEAN NOT NULL
        DEFAULT FALSE
        CHECK (NOT paid_usage_authorized),

    automatic_retries_authorized BOOLEAN NOT NULL
        DEFAULT FALSE
        CHECK (NOT automatic_retries_authorized),

    paid_fallback_authorized BOOLEAN NOT NULL
        DEFAULT FALSE
        CHECK (NOT paid_fallback_authorized),

    rendering_authorized BOOLEAN NOT NULL
        DEFAULT FALSE
        CHECK (NOT rendering_authorized),

    automatic_dispatch_authorized BOOLEAN NOT NULL
        DEFAULT FALSE
        CHECK (NOT automatic_dispatch_authorized),

    publication_authorized BOOLEAN NOT NULL
        DEFAULT FALSE
        CHECK (NOT publication_authorized),

    approval_notes TEXT NOT NULL
        CHECK (length(btrim(approval_notes)) > 0),

    authorized_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);


CREATE FUNCTION public.validate_media_image_generation_authorization()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
DECLARE
    c RECORD;
BEGIN

    IF TG_OP <> 'INSERT' THEN
        RAISE EXCEPTION
            'Image generation authorizations are immutable';
    END IF;

    SELECT *
    INTO STRICT c
    FROM public.media_image_generation_scope_candidates
    WHERE image_scope_approval_id =
        NEW.image_scope_approval_id;

    IF NEW.scope_context_snapshot
        IS DISTINCT FROM c.scope_context_snapshot
    THEN
        RAISE EXCEPTION
            'Image generation scope snapshot mismatch';
    END IF;

    IF NEW.max_generation_requests
        IS DISTINCT FROM c.approved_image_asset_count
    THEN
        RAISE EXCEPTION
            'Image generation request limit mismatch';
    END IF;

    IF NEW.model_catalog_snapshot->>'provider_model_reference'
            IS DISTINCT FROM NEW.provider_model_reference::TEXT
        OR NEW.model_catalog_snapshot->>'terms_url'
            IS DISTINCT FROM NEW.terms_url
        OR NEW.model_catalog_snapshot->>'model_license'
            IS DISTINCT FROM NEW.model_license
    THEN
        RAISE EXCEPTION
            'Provider metadata snapshot mismatch';
    END IF;

    RETURN NEW;
END;
$$;


CREATE TRIGGER trg_validate_media_image_generation_authorization
BEFORE INSERT OR UPDATE OR DELETE
ON public.media_image_generation_authorizations
FOR EACH ROW
EXECUTE FUNCTION public.validate_media_image_generation_authorization();


CREATE VIEW public.media_image_generation_eligible_context
WITH (security_invoker = true)
AS
SELECT
    c.*,
    a.id AS generation_authorization_id,
    a.authorization_version,
    a.authorization_scope,
    a.reviewer_identifier AS generation_reviewer_identifier,
    a.provider,
    a.model_id,
    a.cloudflare_account_id,
    a.provider_model_reference,
    a.model_catalog_snapshot,
    a.billing_plan,
    a.billing_plan_verification,
    a.billing_plan_independently_verified,
    a.terms_url,
    a.model_license,
    a.max_generation_requests,
    a.requests_per_asset,
    a.diffusion_steps,
    a.provider_selection_approved,
    a.image_generation_authorized,
    a.paid_usage_authorized,
    a.automatic_retries_authorized,
    a.paid_fallback_authorized,
    a.rendering_authorized,
    a.automatic_dispatch_authorized,
    a.publication_authorized,
    jsonb_build_object(
        'scope_context_snapshot',
            c.scope_context_snapshot,
        'generation_authorization_snapshot',
            to_jsonb(a)
                - 'authorized_at'
                - 'scope_context_snapshot'
    ) AS context_snapshot
FROM public.media_image_generation_scope_candidates c
JOIN public.media_image_generation_authorizations a
    ON a.image_scope_approval_id = c.image_scope_approval_id
    AND a.scope_context_snapshot = c.scope_context_snapshot
    AND a.max_generation_requests = c.approved_image_asset_count
WHERE a.provider_selection_approved = TRUE
    AND a.image_generation_authorized = TRUE
    AND a.paid_usage_authorized = FALSE
    AND a.automatic_retries_authorized = FALSE
    AND a.paid_fallback_authorized = FALSE
    AND a.rendering_authorized = FALSE
    AND a.automatic_dispatch_authorized = FALSE
    AND a.publication_authorized = FALSE;


CREATE VIEW public.media_image_request_candidates
WITH (security_invoker = true)
AS
SELECT
    e.generation_authorization_id,
    e.provider,
    e.model_id,
    e.cloudflare_account_id,
    e.diffusion_steps,
    a.asset->>'asset_id' AS asset_id,
    a.asset AS asset_scope_snapshot,
    jsonb_build_object(
        'prompt',
        'Create one original static illustration. '
        || (a.asset->>'draft_instructions')
        || ' Use clean flat geometric illustration styling and balanced composition. Keep suitable margins for later video composition. Do not add text overlays, logos or verification marks.',
        'steps',
        e.diffusion_steps
    ) AS request_payload
FROM public.media_image_generation_eligible_context e
CROSS JOIN LATERAL
    jsonb_array_elements(
        e.approved_asset_scope
    ) AS a(asset);


CREATE TABLE public.media_image_generation_runs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    generation_authorization_id UUID NOT NULL
        REFERENCES public.media_image_generation_authorizations(id)
        ON DELETE RESTRICT,

    context_snapshot JSONB NOT NULL
        CHECK (jsonb_typeof(context_snapshot) = 'object'),

    n8n_execution_id TEXT NOT NULL UNIQUE
        CHECK (length(btrim(n8n_execution_id)) > 0),

    generation_version TEXT NOT NULL
        DEFAULT 'image_generation_v1'
        CHECK (
            generation_version = 'image_generation_v1'
        ),

    execution_mode TEXT NOT NULL
        CHECK (
            execution_mode IN (
                'live_draft',
                'controlled_failure_test'
            )
        ),

    expected_request_count INTEGER NOT NULL
        CHECK (expected_request_count BETWEEN 1 AND 4),

    status TEXT NOT NULL DEFAULT 'running'
        CHECK (status IN ('running', 'completed', 'failed')),

    failed_stage TEXT,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMPTZ,
    failed_at TIMESTAMPTZ,

    UNIQUE (id, generation_authorization_id),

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
            AND length(btrim(
                COALESCE(failed_stage, '')
            )) > 0
        )
    ),

    CHECK (
        execution_mode <> 'controlled_failure_test'
        OR status <> 'completed'
    )
);


CREATE UNIQUE INDEX uq_media_image_generation_live_run
ON public.media_image_generation_runs (
    generation_authorization_id
)
WHERE execution_mode = 'live_draft';


CREATE INDEX idx_media_image_generation_runs_created
ON public.media_image_generation_runs (
    created_at DESC
);


CREATE TABLE public.media_image_generation_requests (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    image_generation_run_id UUID NOT NULL,

    generation_authorization_id UUID NOT NULL,

    asset_id TEXT NOT NULL
        CHECK (length(btrim(asset_id)) > 0),

    asset_scope_snapshot JSONB NOT NULL
        CHECK (
            jsonb_typeof(asset_scope_snapshot) = 'object'
            AND asset_scope_snapshot->>'asset_id' = asset_id
        ),

    request_payload JSONB NOT NULL
        CHECK (
            jsonb_typeof(request_payload) = 'object'
            AND jsonb_typeof(request_payload->'prompt')
                IS NOT DISTINCT FROM 'string'
            AND length(
                btrim(request_payload->>'prompt')
            ) BETWEEN 1 AND 2048
            AND request_payload @> '{"steps": 4}'::JSONB
        ),

    status TEXT NOT NULL DEFAULT 'running'
        CHECK (status IN ('running', 'completed', 'failed')),

    failed_stage TEXT,

    reserved_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMPTZ,
    failed_at TIMESTAMPTZ,

    CONSTRAINT fk_image_request_generation_run
        FOREIGN KEY (
            image_generation_run_id,
            generation_authorization_id
        )
        REFERENCES public.media_image_generation_runs (
            id,
            generation_authorization_id
        )
        ON DELETE RESTRICT,

    UNIQUE (
        generation_authorization_id,
        asset_id
    ),

    UNIQUE (
        id,
        image_generation_run_id,
        generation_authorization_id,
        asset_id
    ),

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
            AND length(btrim(
                COALESCE(failed_stage, '')
            )) > 0
        )
    )
);


CREATE INDEX idx_media_image_requests_run
ON public.media_image_generation_requests (
    image_generation_run_id,
    reserved_at
);


CREATE TABLE public.media_generated_images (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    image_generation_request_id UUID NOT NULL UNIQUE,

    image_generation_run_id UUID NOT NULL,

    generation_authorization_id UUID NOT NULL,

    asset_id TEXT NOT NULL,

    image_bytes BYTEA NOT NULL
        CHECK (
            octet_length(image_bytes)
                BETWEEN 1 AND 8388608
        ),

    image_mime_type TEXT NOT NULL
        CHECK (
            image_mime_type IN (
                'image/jpeg',
                'image/png'
            )
        ),

    width_pixels INTEGER NOT NULL
        CHECK (width_pixels BETWEEN 1 AND 4096),

    height_pixels INTEGER NOT NULL
        CHECK (height_pixels BETWEEN 1 AND 4096),

    byte_count INTEGER
        GENERATED ALWAYS AS (
            octet_length(image_bytes)
        ) STORED,

    image_sha256 TEXT
        GENERATED ALWAYS AS (
            encode(sha256(image_bytes), 'hex')
        ) STORED,

    provider_response_metadata JSONB NOT NULL
        CHECK (
            jsonb_typeof(provider_response_metadata) = 'object'
            AND provider_response_metadata
                @> '{"success": true}'::JSONB
            AND NOT (provider_response_metadata ? 'image')
            AND octet_length(
                provider_response_metadata::TEXT
            ) <= 16384
        ),

    asset_status TEXT NOT NULL
        DEFAULT 'generated_unverified_draft'
        CHECK (
            asset_status = 'generated_unverified_draft'
        ),

    review_status TEXT NOT NULL DEFAULT 'pending_review'
        CHECK (review_status = 'pending_review'),

    licensing_status TEXT NOT NULL
        DEFAULT 'pending_verification'
        CHECK (
            licensing_status = 'pending_verification'
        ),

    visual_review_completed BOOLEAN NOT NULL
        DEFAULT FALSE
        CHECK (NOT visual_review_completed),

    asset_licensing_verified BOOLEAN NOT NULL
        DEFAULT FALSE
        CHECK (NOT asset_licensing_verified),

    rendering_authorized BOOLEAN NOT NULL
        DEFAULT FALSE
        CHECK (NOT rendering_authorized),

    automatic_dispatch_authorized BOOLEAN NOT NULL
        DEFAULT FALSE
        CHECK (NOT automatic_dispatch_authorized),

    publication_authorized BOOLEAN NOT NULL
        DEFAULT FALSE
        CHECK (NOT publication_authorized),

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT fk_generated_image_request
        FOREIGN KEY (
            image_generation_request_id,
            image_generation_run_id,
            generation_authorization_id,
            asset_id
        )
        REFERENCES public.media_image_generation_requests (
            id,
            image_generation_run_id,
            generation_authorization_id,
            asset_id
        )
        ON DELETE RESTRICT,

    UNIQUE (
        generation_authorization_id,
        asset_id
    ),

    CHECK (
        (
            image_mime_type = 'image/jpeg'
            AND substring(image_bytes FROM 1 FOR 3) =
                decode('ffd8ff', 'hex')
        )
        OR
        (
            image_mime_type = 'image/png'
            AND substring(image_bytes FROM 1 FOR 8) =
                decode('89504e470d0a1a0a', 'hex')
        )
    )
);


CREATE INDEX idx_media_generated_images_run
ON public.media_generated_images (
    image_generation_run_id,
    created_at
);


CREATE FUNCTION public.validate_media_image_generation_run()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
DECLARE
    c RECORD;
    actual_request_count INTEGER;
    completed_image_count INTEGER;
BEGIN

    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION
            'Image generation run records cannot be deleted';
    END IF;

    IF TG_OP = 'INSERT' THEN

        IF NEW.status <> 'running' THEN
            RAISE EXCEPTION
                'New image generation run must start in running state';
        END IF;

    ELSE

        IF OLD.status <> 'running'
            OR NEW.status NOT IN ('completed', 'failed')
        THEN
            RAISE EXCEPTION
                'Invalid image generation run transition';
        END IF;

        IF ROW(
            NEW.id,
            NEW.generation_authorization_id,
            NEW.context_snapshot,
            NEW.n8n_execution_id,
            NEW.generation_version,
            NEW.execution_mode,
            NEW.expected_request_count,
            NEW.created_at
        ) IS DISTINCT FROM ROW(
            OLD.id,
            OLD.generation_authorization_id,
            OLD.context_snapshot,
            OLD.n8n_execution_id,
            OLD.generation_version,
            OLD.execution_mode,
            OLD.expected_request_count,
            OLD.created_at
        ) THEN
            RAISE EXCEPTION
                'Image generation run identity or snapshot cannot change';
        END IF;

    END IF;

    IF NEW.status <> 'failed' THEN

        SELECT *
        INTO STRICT c
        FROM public.media_image_generation_eligible_context
        WHERE generation_authorization_id =
            NEW.generation_authorization_id;

        IF NEW.context_snapshot
                IS DISTINCT FROM c.context_snapshot
            OR NEW.expected_request_count
                IS DISTINCT FROM c.max_generation_requests
        THEN
            RAISE EXCEPTION
                'Image generation run context mismatch';
        END IF;

    END IF;

    IF NEW.status = 'completed' THEN

        IF NEW.execution_mode <> 'live_draft' THEN
            RAISE EXCEPTION
                'Controlled failure test cannot complete';
        END IF;

        SELECT
            COUNT(*)::INTEGER,
            COUNT(*) FILTER (
                WHERE q.status = 'completed'
                    AND i.id IS NOT NULL
            )::INTEGER
        INTO
            actual_request_count,
            completed_image_count
        FROM public.media_image_generation_requests q
        LEFT JOIN public.media_generated_images i
            ON i.image_generation_request_id = q.id
            AND i.image_generation_run_id =
                q.image_generation_run_id
            AND i.generation_authorization_id =
                q.generation_authorization_id
            AND i.asset_id = q.asset_id
        WHERE q.image_generation_run_id = NEW.id
            AND q.generation_authorization_id =
                NEW.generation_authorization_id;

        IF actual_request_count
                <> NEW.expected_request_count
            OR completed_image_count
                <> NEW.expected_request_count
        THEN
            RAISE EXCEPTION
                'All authorized image drafts must be persisted before completion';
        END IF;

    END IF;

    RETURN NEW;
END;
$$;


CREATE TRIGGER trg_validate_media_image_generation_run
BEFORE INSERT OR UPDATE OR DELETE
ON public.media_image_generation_runs
FOR EACH ROW
EXECUTE FUNCTION public.validate_media_image_generation_run();


CREATE FUNCTION public.validate_media_image_generation_request()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
DECLARE
    parent_run RECORD;
    eligible RECORD;
    reserved_count INTEGER;
BEGIN

    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION
            'Image generation request reservations cannot be deleted';
    END IF;

    IF TG_OP = 'INSERT' THEN

        IF NEW.status <> 'running' THEN
            RAISE EXCEPTION
                'New image request must start in running state';
        END IF;

    ELSE

        IF OLD.status <> 'running'
            OR NEW.status NOT IN ('completed', 'failed')
        THEN
            RAISE EXCEPTION
                'Invalid image request status transition';
        END IF;

        IF ROW(
            NEW.id,
            NEW.image_generation_run_id,
            NEW.generation_authorization_id,
            NEW.asset_id,
            NEW.asset_scope_snapshot,
            NEW.request_payload,
            NEW.reserved_at
        ) IS DISTINCT FROM ROW(
            OLD.id,
            OLD.image_generation_run_id,
            OLD.generation_authorization_id,
            OLD.asset_id,
            OLD.asset_scope_snapshot,
            OLD.request_payload,
            OLD.reserved_at
        ) THEN
            RAISE EXCEPTION
                'Image request identity or payload cannot change';
        END IF;

        IF NEW.status = 'failed' THEN
            RETURN NEW;
        END IF;

    END IF;

    SELECT *
    INTO STRICT parent_run
    FROM public.media_image_generation_runs
    WHERE id = NEW.image_generation_run_id
        AND generation_authorization_id =
            NEW.generation_authorization_id
    FOR UPDATE;

    IF parent_run.status <> 'running'
        OR parent_run.execution_mode <> 'live_draft'
    THEN
        RAISE EXCEPTION
            'Image requests require an eligible running live draft run';
    END IF;

    SELECT
        e.context_snapshot,
        e.max_generation_requests,
        q.asset_scope_snapshot,
        q.request_payload
    INTO STRICT eligible
    FROM public.media_image_generation_eligible_context e
    JOIN public.media_image_request_candidates q
        ON q.generation_authorization_id =
            e.generation_authorization_id
    WHERE e.generation_authorization_id =
        NEW.generation_authorization_id
        AND q.asset_id = NEW.asset_id;

    IF parent_run.context_snapshot
            IS DISTINCT FROM eligible.context_snapshot
        OR NEW.asset_scope_snapshot
            IS DISTINCT FROM eligible.asset_scope_snapshot
        OR NEW.request_payload
            IS DISTINCT FROM eligible.request_payload
    THEN
        RAISE EXCEPTION
            'Unauthorized image asset or request payload mismatch';
    END IF;

    IF TG_OP = 'INSERT' THEN

        SELECT COUNT(*)::INTEGER
        INTO reserved_count
        FROM public.media_image_generation_requests
        WHERE generation_authorization_id =
            NEW.generation_authorization_id;

        IF reserved_count >= eligible.max_generation_requests THEN
            RAISE EXCEPTION
                'Authorized image request limit reached';
        END IF;

    END IF;

    IF NEW.status = 'completed'
        AND NOT EXISTS (
            SELECT 1
            FROM public.media_generated_images i
            WHERE i.image_generation_request_id = NEW.id
                AND i.image_generation_run_id =
                    NEW.image_generation_run_id
                AND i.generation_authorization_id =
                    NEW.generation_authorization_id
                AND i.asset_id = NEW.asset_id
                AND i.review_status = 'pending_review'
                AND i.licensing_status = 'pending_verification'
                AND i.rendering_authorized = FALSE
                AND i.publication_authorized = FALSE
        )
    THEN
        RAISE EXCEPTION
            'Persisted image draft required before request completion';
    END IF;

    RETURN NEW;
END;
$$;


CREATE TRIGGER trg_validate_media_image_generation_request
BEFORE INSERT OR UPDATE OR DELETE
ON public.media_image_generation_requests
FOR EACH ROW
EXECUTE FUNCTION public.validate_media_image_generation_request();


CREATE FUNCTION public.validate_media_generated_image()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
DECLARE
    request_record RECORD;
    parent_run RECORD;
    eligible RECORD;
BEGIN

    IF TG_OP <> 'INSERT' THEN
        RAISE EXCEPTION
            'Generated image draft records are immutable';
    END IF;

    SELECT *
    INTO STRICT request_record
    FROM public.media_image_generation_requests
    WHERE id = NEW.image_generation_request_id
        AND image_generation_run_id =
            NEW.image_generation_run_id
        AND generation_authorization_id =
            NEW.generation_authorization_id
        AND asset_id = NEW.asset_id
    FOR UPDATE;

    IF request_record.status <> 'running' THEN
        RAISE EXCEPTION
            'Generated image requires a running request';
    END IF;

    SELECT *
    INTO STRICT parent_run
    FROM public.media_image_generation_runs
    WHERE id = NEW.image_generation_run_id
        AND generation_authorization_id =
            NEW.generation_authorization_id
    FOR UPDATE;

    IF parent_run.status <> 'running'
        OR parent_run.execution_mode <> 'live_draft'
    THEN
        RAISE EXCEPTION
            'Generated image requires a running live draft run';
    END IF;

    SELECT
        e.context_snapshot,
        e.provider,
        e.model_id,
        q.asset_scope_snapshot,
        q.request_payload
    INTO STRICT eligible
    FROM public.media_image_generation_eligible_context e
    JOIN public.media_image_request_candidates q
        ON q.generation_authorization_id =
            e.generation_authorization_id
    WHERE e.generation_authorization_id =
        NEW.generation_authorization_id
        AND q.asset_id = NEW.asset_id;

    IF parent_run.context_snapshot
            IS DISTINCT FROM eligible.context_snapshot
        OR request_record.asset_scope_snapshot
            IS DISTINCT FROM eligible.asset_scope_snapshot
        OR request_record.request_payload
            IS DISTINCT FROM eligible.request_payload
    THEN
        RAISE EXCEPTION
            'Generated image authorization context mismatch';
    END IF;

    IF NEW.provider_response_metadata->>'requested_provider'
            IS DISTINCT FROM eligible.provider
        OR NEW.provider_response_metadata->>'requested_model_id'
            IS DISTINCT FROM eligible.model_id
        OR NEW.provider_response_metadata->>'asset_id'
            IS DISTINCT FROM NEW.asset_id
        OR NEW.provider_response_metadata->>'request_id'
            IS DISTINCT FROM NEW.image_generation_request_id::TEXT
    THEN
        RAISE EXCEPTION
            'Generated image response metadata mismatch';
    END IF;

    RETURN NEW;
END;
$$;


CREATE TRIGGER trg_validate_media_generated_image
BEFORE INSERT OR UPDATE OR DELETE
ON public.media_generated_images
FOR EACH ROW
EXECUTE FUNCTION public.validate_media_generated_image();


REVOKE ALL
ON public.media_image_generation_scope_candidates,
   public.media_image_generation_authorizations,
   public.media_image_generation_eligible_context,
   public.media_image_request_candidates,
   public.media_image_generation_runs,
   public.media_image_generation_requests,
   public.media_generated_images
FROM PUBLIC;


REVOKE EXECUTE
ON FUNCTION
    public.validate_media_image_generation_authorization(),
    public.validate_media_image_generation_run(),
    public.validate_media_image_generation_request(),
    public.validate_media_generated_image()
FROM PUBLIC;

COMMIT;
