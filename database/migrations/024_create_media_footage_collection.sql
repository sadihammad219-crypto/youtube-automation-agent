BEGIN;

CREATE VIEW public.media_footage_eligible_context
WITH (security_invoker = true)
AS

WITH eligible AS (
    SELECT
        s.id AS storyboard_id,
        r.id AS storyboard_run_id,
        e.channel_profile_id,
        e.script_approval_id,
        e.creative_agent_plan_id,
        e.scriptwriter_script_id,
        e.script_revision_id,
        e.script_version_number,
        e.script_title,
        s.storyboard_version,
        s.scene_count,
        s.asset_requirement_count,
        s.review_warning_count,
        s.storyboard_payload,
        r.context_snapshot AS storyboard_context_snapshot,

        footage.stock_footage_count,
        footage.footage_assets

    FROM public.media_storyboards s

    JOIN public.media_storyboard_runs r
        ON r.id = s.storyboard_run_id

    JOIN public.media_storyboard_eligible_context e
        ON e.script_approval_id = r.script_approval_id
        AND e.creative_agent_plan_id =
            r.creative_agent_plan_id
        AND e.context_snapshot = r.context_snapshot

    CROSS JOIN LATERAL (
        SELECT
            COUNT(*)::INTEGER AS stock_footage_count,

            COALESCE(
                jsonb_agg(a.asset ORDER BY a.pos),
                '[]'::JSONB
            ) AS footage_assets

        FROM jsonb_array_elements(
            s.storyboard_payload->'asset_manifest'
        ) WITH ORDINALITY AS a(asset, pos)

        WHERE a.asset->>'asset_type' =
            'stock_footage_candidate'
    ) footage

    WHERE r.status = 'completed'
        AND r.completed_at IS NOT NULL
        AND s.creative_agent_plan_id =
            r.creative_agent_plan_id
        AND s.storyboard_version =
            r.storyboard_version
        AND s.storyboard_payload =
            e.storyboard_payload
        AND s.review_status = 'pending_review'
        AND s.storyboard_approved = FALSE
        AND s.media_generation_authorized = FALSE
        AND s.rendering_authorized = FALSE
        AND s.automatic_dispatch_authorized = FALSE
        AND s.publication_authorized = FALSE

        AND NOT EXISTS (
            SELECT 1
            FROM jsonb_array_elements(
                footage.footage_assets
            ) AS f(asset)
            WHERE NOT (
                f.asset @> '{
                    "asset_status": "planned_not_generated",
                    "licensing_status": "pending_verification"
                }'::JSONB
            )
        )
)

SELECT
    e.*,

    (e.stock_footage_count > 0)
        AS footage_required,

    jsonb_build_object(
        'storyboard_id', e.storyboard_id,
        'storyboard_run_id', e.storyboard_run_id,
        'channel_profile_id', e.channel_profile_id,
        'script_approval_id', e.script_approval_id,
        'script_version_number', e.script_version_number,
        'storyboard_payload', e.storyboard_payload,
        'storyboard_context_snapshot',
            e.storyboard_context_snapshot,
        'stock_footage_count', e.stock_footage_count,
        'footage_assets', e.footage_assets
    ) AS context_snapshot

FROM eligible e;


CREATE VIEW public.media_footage_scope_candidates
WITH (security_invoker = true)
AS

SELECT
    e.storyboard_id,
    e.channel_profile_id,
    e.script_approval_id,
    e.script_version_number,
    e.script_title,

    a.asset->>'asset_id' AS asset_id,
    a.asset->>'scene_id' AS scene_id,
    a.asset->>'description' AS asset_description,

    a.asset AS asset_snapshot,
    e.context_snapshot

FROM public.media_footage_eligible_context e

CROSS JOIN LATERAL jsonb_array_elements(
    e.footage_assets
) AS a(asset)

WHERE e.footage_required = TRUE;


CREATE TABLE public.media_footage_search_authorizations (

    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    storyboard_id UUID NOT NULL
        REFERENCES public.media_storyboards(id)
        ON DELETE RESTRICT,

    asset_id TEXT NOT NULL
        CHECK (length(btrim(asset_id)) > 0),

    context_snapshot JSONB NOT NULL
        CHECK (jsonb_typeof(context_snapshot) = 'object'),

    asset_snapshot JSONB NOT NULL
        CHECK (jsonb_typeof(asset_snapshot) = 'object'),

    reviewer_identifier TEXT NOT NULL
        CHECK (length(btrim(reviewer_identifier)) > 0),

    approval_reason TEXT NOT NULL
        CHECK (length(btrim(approval_reason)) > 0),

    approved_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    provider TEXT NOT NULL DEFAULT 'pixabay'
        CHECK (provider = 'pixabay'),

    billing_plan TEXT NOT NULL DEFAULT 'free'
        CHECK (billing_plan = 'free'),

    approved_query TEXT NOT NULL
        CHECK (
            length(approved_query) BETWEEN 1 AND 100
            AND approved_query = lower(
                btrim(
                    regexp_replace(
                        approved_query,
                        '[[:space:]]+',
                        ' ',
                        'g'
                    )
                )
            )
        ),

    search_policy_version TEXT NOT NULL
        DEFAULT 'pixabay_video_search_v1'
        CHECK (
            search_policy_version =
                'pixabay_video_search_v1'
        ),

    result_limit INTEGER NOT NULL DEFAULT 5
        CHECK (result_limit = 5),

    search_language TEXT NOT NULL DEFAULT 'en'
        CHECK (search_language = 'en'),

    video_type TEXT NOT NULL DEFAULT 'film'
        CHECK (video_type = 'film'),

    safe_search BOOLEAN NOT NULL DEFAULT TRUE
        CHECK (safe_search = TRUE),

    cache_hours INTEGER NOT NULL DEFAULT 24
        CHECK (cache_hours = 24),

    max_external_requests INTEGER NOT NULL DEFAULT 1
        CHECK (max_external_requests = 1),

    approval_scope TEXT NOT NULL
        DEFAULT 'footage_candidate_search_only'
        CHECK (
            approval_scope =
                'footage_candidate_search_only'
        ),

    search_authorized BOOLEAN NOT NULL DEFAULT TRUE
        CHECK (search_authorized = TRUE),

    paid_usage_authorized BOOLEAN NOT NULL DEFAULT FALSE
        CHECK (paid_usage_authorized = FALSE),

    automatic_retries_authorized BOOLEAN NOT NULL DEFAULT FALSE
        CHECK (automatic_retries_authorized = FALSE),

    download_authorized BOOLEAN NOT NULL DEFAULT FALSE
        CHECK (download_authorized = FALSE),

    rendering_authorized BOOLEAN NOT NULL DEFAULT FALSE
        CHECK (rendering_authorized = FALSE),

    automatic_dispatch_authorized BOOLEAN NOT NULL DEFAULT FALSE
        CHECK (automatic_dispatch_authorized = FALSE),

    publication_authorized BOOLEAN NOT NULL DEFAULT FALSE
        CHECK (publication_authorized = FALSE),

    UNIQUE (id, storyboard_id, asset_id)
);


CREATE INDEX idx_media_footage_search_auth_storyboard
ON public.media_footage_search_authorizations (
    storyboard_id,
    asset_id,
    approved_at DESC
);


CREATE FUNCTION public.validate_media_footage_search_authorization()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
DECLARE
    candidate RECORD;
BEGIN

    IF TG_OP <> 'INSERT' THEN
        RAISE EXCEPTION
            'Footage search authorization is immutable';
    END IF;

    SELECT *
    INTO candidate

    FROM public.media_footage_scope_candidates

    WHERE storyboard_id = NEW.storyboard_id
        AND asset_id = NEW.asset_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'No eligible stock footage asset requirement';
    END IF;

    IF NEW.context_snapshot
            IS DISTINCT FROM candidate.context_snapshot
        OR NEW.asset_snapshot
            IS DISTINCT FROM candidate.asset_snapshot
    THEN
        RAISE EXCEPTION
            'Footage approval snapshot mismatch';
    END IF;

    RETURN NEW;

END;
$$;


CREATE TRIGGER trg_validate_media_footage_search_authorization
BEFORE INSERT OR UPDATE OR DELETE
ON public.media_footage_search_authorizations
FOR EACH ROW
EXECUTE FUNCTION
    public.validate_media_footage_search_authorization();


CREATE VIEW public.media_footage_search_approved_context
WITH (security_invoker = true)
AS

SELECT
    a.id AS search_authorization_id,
    a.storyboard_id,
    c.channel_profile_id,
    c.script_approval_id,
    c.script_version_number,
    c.script_title,
    a.asset_id,
    c.scene_id,
    c.asset_description,
    a.asset_snapshot,
    a.context_snapshot,
    a.provider,
    a.billing_plan,
    a.approved_query,
    a.search_policy_version,
    a.result_limit,
    a.search_language,
    a.video_type,
    a.safe_search,
    a.cache_hours,
    a.max_external_requests,
    a.search_authorized,
    a.paid_usage_authorized,
    a.automatic_retries_authorized,
    a.download_authorized,
    a.rendering_authorized,
    a.automatic_dispatch_authorized,
    a.publication_authorized

FROM public.media_footage_search_authorizations a

JOIN public.media_footage_scope_candidates c
    ON c.storyboard_id = a.storyboard_id
    AND c.asset_id = a.asset_id
    AND c.context_snapshot = a.context_snapshot
    AND c.asset_snapshot = a.asset_snapshot

WHERE a.search_authorized = TRUE
    AND a.paid_usage_authorized = FALSE
    AND a.download_authorized = FALSE
    AND a.automatic_retries_authorized = FALSE
    AND a.rendering_authorized = FALSE
    AND a.automatic_dispatch_authorized = FALSE
    AND a.publication_authorized = FALSE;


REVOKE ALL
ON public.media_footage_eligible_context,
   public.media_footage_scope_candidates,
   public.media_footage_search_authorizations,
   public.media_footage_search_approved_context
FROM PUBLIC;

REVOKE EXECUTE
ON FUNCTION
    public.validate_media_footage_search_authorization()
FROM PUBLIC;


CREATE TABLE public.media_footage_collection_runs (

    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    storyboard_id UUID NOT NULL
        REFERENCES public.media_storyboards(id)
        ON DELETE RESTRICT,

    search_authorization_id UUID,

    asset_id TEXT,

    context_snapshot JSONB NOT NULL
        CHECK (jsonb_typeof(context_snapshot) = 'object'),

    n8n_execution_id TEXT NOT NULL UNIQUE
        CHECK (length(btrim(n8n_execution_id)) > 0),

    collection_version TEXT NOT NULL
        DEFAULT 'footage_collection_v1'
        CHECK (
            collection_version =
                'footage_collection_v1'
        ),

    collection_mode TEXT NOT NULL
        CHECK (
            collection_mode IN (
                'not_required',
                'authorized_search'
            )
        ),

    status TEXT NOT NULL DEFAULT 'running'
        CHECK (
            status IN (
                'running',
                'completed',
                'failed'
            )
        ),

    failed_stage TEXT,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMPTZ,
    failed_at TIMESTAMPTZ,

    FOREIGN KEY (
        search_authorization_id,
        storyboard_id,
        asset_id
    )
    REFERENCES public.media_footage_search_authorizations (
        id,
        storyboard_id,
        asset_id
    )
    ON DELETE RESTRICT,

    UNIQUE (search_authorization_id),

    UNIQUE (
        id,
        search_authorization_id
    ),

    CHECK (
        (
            collection_mode = 'not_required'
            AND search_authorization_id IS NULL
            AND asset_id IS NULL
        )
        OR
        (
            collection_mode = 'authorized_search'
            AND search_authorization_id IS NOT NULL
            AND asset_id IS NOT NULL
        )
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
            AND failed_stage IS NOT NULL
            AND length(btrim(failed_stage)) > 0
        )
    )
);


CREATE INDEX idx_media_footage_runs_storyboard_created
ON public.media_footage_collection_runs (
    storyboard_id,
    created_at DESC
);


CREATE TABLE public.media_footage_search_requests (

    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    footage_collection_run_id UUID NOT NULL UNIQUE,

    search_authorization_id UUID NOT NULL
        REFERENCES public.media_footage_search_authorizations(id)
        ON DELETE RESTRICT,

    request_mode TEXT NOT NULL
        CHECK (
            request_mode IN (
                'external_api',
                'cache_hit'
            )
        ),

    search_policy_version TEXT NOT NULL
        DEFAULT 'pixabay_video_search_v1'
        CHECK (
            search_policy_version =
                'pixabay_video_search_v1'
        ),

    search_query TEXT NOT NULL
        CHECK (
            length(search_query) BETWEEN 1 AND 100
            AND search_query = lower(
                btrim(
                    regexp_replace(
                        search_query,
                        '[[:space:]]+',
                        ' ',
                        'g'
                    )
                )
            )
        ),

    request_payload JSONB NOT NULL
        CHECK (jsonb_typeof(request_payload) = 'object'),

    response_cache_id UUID,

    status TEXT NOT NULL DEFAULT 'running'
        CHECK (
            status IN (
                'running',
                'completed',
                'failed'
            )
        ),

    failed_stage TEXT,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMPTZ,
    failed_at TIMESTAMPTZ,

    FOREIGN KEY (
        footage_collection_run_id,
        search_authorization_id
    )
    REFERENCES public.media_footage_collection_runs (
        id,
        search_authorization_id
    )
    ON DELETE RESTRICT,

    UNIQUE (search_authorization_id),

    UNIQUE (
        id,
        search_query,
        search_policy_version
    ),

    CHECK (
        request_payload = jsonb_build_object(
            'q', search_query,
            'lang', 'en',
            'video_type', 'film',
            'safesearch', TRUE,
            'page', 1,
            'per_page', 5,
            'order', 'popular'
        )
    ),

    CHECK (
        request_mode <> 'cache_hit'
        OR response_cache_id IS NOT NULL
    ),

    CHECK (
        request_mode <> 'external_api'
        OR status <> 'running'
        OR response_cache_id IS NULL
    ),

    CHECK (
        status <> 'completed'
        OR response_cache_id IS NOT NULL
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
            AND failed_stage IS NOT NULL
            AND length(btrim(failed_stage)) > 0
        )
    )
);


CREATE INDEX idx_media_footage_requests_query_created
ON public.media_footage_search_requests (
    search_policy_version,
    search_query,
    created_at DESC
);


CREATE UNIQUE INDEX uq_media_footage_active_external_query
ON public.media_footage_search_requests (
    search_policy_version,
    search_query
)
WHERE request_mode = 'external_api'
    AND status = 'running';


CREATE TABLE public.media_footage_search_cache (

    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    source_request_id UUID NOT NULL UNIQUE,

    search_query TEXT NOT NULL
        CHECK (
            length(search_query) BETWEEN 1 AND 100
        ),

    search_policy_version TEXT NOT NULL
        DEFAULT 'pixabay_video_search_v1'
        CHECK (
            search_policy_version =
                'pixabay_video_search_v1'
        ),

    provider TEXT NOT NULL DEFAULT 'pixabay'
        CHECK (provider = 'pixabay'),

    response_payload JSONB NOT NULL,

    result_count INTEGER
        GENERATED ALWAYS AS (
            jsonb_array_length(response_payload->'hits')
        ) STORED,

    cached_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    expires_at TIMESTAMPTZ NOT NULL
        DEFAULT (NOW() + INTERVAL '24 hours'),

    FOREIGN KEY (
        source_request_id,
        search_query,
        search_policy_version
    )
    REFERENCES public.media_footage_search_requests (
        id,
        search_query,
        search_policy_version
    )
    ON DELETE RESTRICT,

    UNIQUE (
        id,
        search_query,
        search_policy_version
    ),

    CHECK (
        expires_at = cached_at + INTERVAL '24 hours'
    ),

    CHECK (
        jsonb_typeof(response_payload) = 'object'

        AND jsonb_typeof(response_payload->'hits')
            IS NOT DISTINCT FROM 'array'

        AND jsonb_typeof(response_payload->'total')
            IS NOT DISTINCT FROM 'number'

        AND jsonb_typeof(response_payload->'totalHits')
            IS NOT DISTINCT FROM 'number'

        AND response_payload ?& ARRAY[
            'total',
            'totalHits',
            'hits'
        ]

        AND NOT (response_payload ? 'key')

        AND octet_length(response_payload::TEXT)
            <= 262144
    ),

    CHECK (
        result_count IS NOT NULL
        AND result_count BETWEEN 0 AND 5
    )
);


CREATE INDEX idx_media_footage_cache_query_expiry
ON public.media_footage_search_cache (
    search_policy_version,
    search_query,
    expires_at DESC
);


ALTER TABLE public.media_footage_search_requests
ADD CONSTRAINT fk_media_footage_request_response_cache
FOREIGN KEY (
    response_cache_id,
    search_query,
    search_policy_version
)
REFERENCES public.media_footage_search_cache (
    id,
    search_query,
    search_policy_version
)
ON DELETE RESTRICT;


REVOKE ALL
ON public.media_footage_collection_runs,
   public.media_footage_search_requests,
   public.media_footage_search_cache
FROM PUBLIC;


CREATE FUNCTION public.validate_media_footage_collection_run()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
DECLARE
    eligible RECORD;
    approved RECORD;
    completed_request_count INTEGER;
BEGIN

    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION
            'Footage collection run cannot be deleted';
    END IF;

    IF TG_OP = 'INSERT' THEN

        IF NEW.status <> 'running' THEN
            RAISE EXCEPTION
                'New footage run must start in running state';
        END IF;

        NEW.created_at := clock_timestamp();

    ELSE

        IF (
            to_jsonb(NEW) - ARRAY[
                'status',
                'completed_at',
                'failed_at',
                'failed_stage'
            ]
        ) IS DISTINCT FROM (
            to_jsonb(OLD) - ARRAY[
                'status',
                'completed_at',
                'failed_at',
                'failed_stage'
            ]
        ) THEN
            RAISE EXCEPTION
                'Footage run context is immutable';
        END IF;

        IF OLD.status <> 'running'
            OR NEW.status NOT IN ('completed', 'failed')
        THEN
            RAISE EXCEPTION
                'Invalid footage run status transition';
        END IF;

        IF NEW.status = 'failed' THEN
            NEW.failed_at := clock_timestamp();
            RETURN NEW;
        END IF;

    END IF;

    SELECT *
    INTO eligible

    FROM public.media_footage_eligible_context

    WHERE storyboard_id = NEW.storyboard_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Invalid footage collection context';
    END IF;

    IF NEW.context_snapshot
        IS DISTINCT FROM eligible.context_snapshot
    THEN
        RAISE EXCEPTION
            'Footage run snapshot mismatch';
    END IF;

    IF NEW.collection_mode = 'not_required' THEN

        IF eligible.stock_footage_count <> 0
            OR NEW.search_authorization_id IS NOT NULL
            OR NEW.asset_id IS NOT NULL
        THEN
            RAISE EXCEPTION
                'Invalid not-required footage run';
        END IF;

    ELSIF NEW.collection_mode = 'authorized_search' THEN

        IF eligible.stock_footage_count = 0 THEN
            RAISE EXCEPTION
                'Storyboard has no stock footage requirements';
        END IF;

        SELECT *
        INTO approved

        FROM public.media_footage_search_approved_context

        WHERE search_authorization_id =
            NEW.search_authorization_id

            AND storyboard_id = NEW.storyboard_id
            AND asset_id = NEW.asset_id;

        IF NOT FOUND THEN
            RAISE EXCEPTION
                'Missing valid footage search authorization';
        END IF;

        IF approved.context_snapshot
            IS DISTINCT FROM NEW.context_snapshot
        THEN
            RAISE EXCEPTION
                'Footage authorization context mismatch';
        END IF;

    ELSE
        RAISE EXCEPTION
            'Unsupported footage collection mode';
    END IF;

    IF TG_OP = 'UPDATE'
        AND NEW.status = 'completed'
    THEN

        IF NEW.collection_mode = 'not_required' THEN

            IF EXISTS (
                SELECT 1
                FROM public.media_footage_search_requests
                WHERE footage_collection_run_id = NEW.id
            ) THEN
                RAISE EXCEPTION
                    'Not-required run cannot contain search requests';
            END IF;

        ELSE

            SELECT COUNT(*)::INTEGER
            INTO completed_request_count

            FROM public.media_footage_search_requests q

            JOIN public.media_footage_search_cache c
                ON c.id = q.response_cache_id

            WHERE q.footage_collection_run_id = NEW.id
                AND q.search_authorization_id =
                    NEW.search_authorization_id
                AND q.status = 'completed'
                AND c.search_query = q.search_query
                AND c.search_policy_version =
                    q.search_policy_version;

            IF completed_request_count <> 1 THEN
                RAISE EXCEPTION
                    'Authorized footage request must complete before run completion';
            END IF;

        END IF;

        NEW.completed_at := clock_timestamp();

    END IF;

    RETURN NEW;

END;
$$;


CREATE TRIGGER trg_validate_media_footage_collection_run
BEFORE INSERT OR UPDATE OR DELETE
ON public.media_footage_collection_runs
FOR EACH ROW
EXECUTE FUNCTION
    public.validate_media_footage_collection_run();


CREATE FUNCTION public.validate_media_footage_search_request()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
DECLARE
    parent_run RECORD;
    approved RECORD;
    cached RECORD;
    current_time_point TIMESTAMPTZ;
BEGIN

    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION
            'Footage search request cannot be deleted';
    END IF;

    IF TG_OP = 'UPDATE' THEN

        IF (
            to_jsonb(NEW) - ARRAY[
                'status',
                'response_cache_id',
                'completed_at',
                'failed_at',
                'failed_stage'
            ]
        ) IS DISTINCT FROM (
            to_jsonb(OLD) - ARRAY[
                'status',
                'response_cache_id',
                'completed_at',
                'failed_at',
                'failed_stage'
            ]
        ) THEN
            RAISE EXCEPTION
                'Footage request payload is immutable';
        END IF;

        IF OLD.status <> 'running'
            OR NEW.status NOT IN ('completed', 'failed')
        THEN
            RAISE EXCEPTION
                'Invalid footage request status transition';
        END IF;

        IF NEW.request_mode = 'cache_hit'
            AND NEW.response_cache_id
                IS DISTINCT FROM OLD.response_cache_id
        THEN
            RAISE EXCEPTION
                'Cache-hit response reference is immutable';
        END IF;

        IF NEW.status = 'failed' THEN

            IF NEW.response_cache_id
                IS DISTINCT FROM OLD.response_cache_id
            THEN
                RAISE EXCEPTION
                    'Failed request cannot change cache reference';
            END IF;

            NEW.failed_at := clock_timestamp();

            RETURN NEW;

        END IF;

    ELSE

        IF NEW.status <> 'running' THEN
            RAISE EXCEPTION
                'New footage search request must start in running state';
        END IF;

    END IF;

    SELECT *
    INTO parent_run

    FROM public.media_footage_collection_runs

    WHERE id = NEW.footage_collection_run_id
        AND search_authorization_id =
            NEW.search_authorization_id

        AND collection_mode = 'authorized_search'
        AND status = 'running';

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Missing running authorized footage collection';
    END IF;

    SELECT *
    INTO approved

    FROM public.media_footage_search_approved_context

    WHERE search_authorization_id =
        NEW.search_authorization_id

        AND storyboard_id = parent_run.storyboard_id
        AND asset_id = parent_run.asset_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Missing eligible footage search approval';
    END IF;

    IF parent_run.context_snapshot
            IS DISTINCT FROM approved.context_snapshot
        OR NEW.search_query
            IS DISTINCT FROM approved.approved_query
        OR NEW.search_policy_version
            IS DISTINCT FROM approved.search_policy_version
    THEN
        RAISE EXCEPTION
            'Unauthorized footage search payload';
    END IF;

    IF TG_OP = 'INSERT' THEN

        PERFORM pg_advisory_xact_lock(
            hashtextextended(
                NEW.search_policy_version ||
                ':' ||
                NEW.search_query,
                0
            )
        );

        current_time_point := clock_timestamp();

        NEW.created_at := current_time_point;

        IF NEW.request_mode = 'external_api' THEN

            IF NEW.response_cache_id IS NOT NULL THEN
                RAISE EXCEPTION
                    'New external request cannot have cache response';
            END IF;

            IF EXISTS (
                SELECT 1
                FROM public.media_footage_search_cache c
                WHERE c.search_query = NEW.search_query
                    AND c.search_policy_version =
                        NEW.search_policy_version
                    AND c.expires_at > current_time_point
            ) THEN
                RAISE EXCEPTION
                    'Valid response cache exists; use cache_hit';
            END IF;

            IF EXISTS (
                SELECT 1
                FROM public.media_footage_search_requests q
                WHERE q.search_query = NEW.search_query
                    AND q.search_policy_version =
                        NEW.search_policy_version
                    AND q.request_mode = 'external_api'
                    AND q.created_at >
                        current_time_point - INTERVAL '24 hours'
            ) THEN
                RAISE EXCEPTION
                    'External search already reserved within 24 hours';
            END IF;

        ELSIF NEW.request_mode = 'cache_hit' THEN

            SELECT *
            INTO cached

            FROM public.media_footage_search_cache

            WHERE id = NEW.response_cache_id

                AND search_query = NEW.search_query

                AND search_policy_version =
                    NEW.search_policy_version

                AND cached_at <= current_time_point

                AND expires_at > current_time_point;

            IF NOT FOUND THEN
                RAISE EXCEPTION
                    'Missing valid 24-hour footage response cache';
            END IF;

        ELSE
            RAISE EXCEPTION
                'Unsupported footage request mode';
        END IF;

    ELSE

        SELECT *
        INTO cached

        FROM public.media_footage_search_cache

        WHERE id = NEW.response_cache_id
            AND search_query = NEW.search_query
            AND search_policy_version =
                NEW.search_policy_version;

        IF NOT FOUND THEN
            RAISE EXCEPTION
                'Missing persisted footage search response';
        END IF;

        IF NEW.request_mode = 'external_api' THEN

            IF cached.source_request_id <> NEW.id
                OR cached.cached_at < NEW.created_at
            THEN
                RAISE EXCEPTION
                    'External response source request mismatch';
            END IF;

        ELSIF NEW.request_mode = 'cache_hit' THEN

            IF cached.cached_at > NEW.created_at
                OR cached.expires_at <= NEW.created_at
            THEN
                RAISE EXCEPTION
                    'Cache was not valid at request reservation';
            END IF;

        END IF;

        NEW.completed_at := clock_timestamp();

    END IF;

    RETURN NEW;

END;
$$;


CREATE TRIGGER trg_validate_media_footage_search_request
BEFORE INSERT OR UPDATE OR DELETE
ON public.media_footage_search_requests
FOR EACH ROW
EXECUTE FUNCTION
    public.validate_media_footage_search_request();


REVOKE EXECUTE
ON FUNCTION
    public.validate_media_footage_collection_run(),
    public.validate_media_footage_search_request()
FROM PUBLIC;


CREATE FUNCTION public.validate_media_footage_search_cache()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
DECLARE
    parent_request RECORD;
    approved RECORD;

    hit JSONB;
    rendition RECORD;

    total_count BIGINT;
    total_hits BIGINT;
    actual_count INTEGER;
    unique_count INTEGER;

BEGIN

    IF TG_OP <> 'INSERT' THEN
        RAISE EXCEPTION
            'Footage response cache is immutable';
    END IF;

    PERFORM pg_advisory_xact_lock(
        hashtextextended(
            NEW.search_policy_version ||
            ':' ||
            NEW.search_query,
            0
        )
    );

    SELECT
        q.id,
        q.search_authorization_id,
        q.search_query,
        q.search_policy_version,
        r.storyboard_id,
        r.asset_id,
        r.context_snapshot

    INTO parent_request

    FROM public.media_footage_search_requests q

    JOIN public.media_footage_collection_runs r
        ON r.id = q.footage_collection_run_id

    WHERE q.id = NEW.source_request_id

        AND q.request_mode = 'external_api'
        AND q.status = 'running'
        AND r.status = 'running'

        AND q.search_query = NEW.search_query

        AND q.search_policy_version =
            NEW.search_policy_version

    FOR SHARE OF q, r;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Missing reserved external footage request';
    END IF;

    SELECT *
    INTO approved

    FROM public.media_footage_search_approved_context

    WHERE search_authorization_id =
        parent_request.search_authorization_id

        AND storyboard_id = parent_request.storyboard_id
        AND asset_id = parent_request.asset_id

        AND context_snapshot =
            parent_request.context_snapshot;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Footage search authorization no longer matches';
    END IF;

    NEW.cached_at := clock_timestamp();

    NEW.expires_at :=
        NEW.cached_at + INTERVAL '24 hours';

    IF EXISTS (
        SELECT 1
        FROM public.media_footage_search_cache c

        WHERE c.search_query = NEW.search_query

            AND c.search_policy_version =
                NEW.search_policy_version

            AND c.expires_at > NEW.cached_at
    ) THEN
        RAISE EXCEPTION
            'A valid cache already exists for this query';
    END IF;

    IF jsonb_typeof(NEW.response_payload)
            IS DISTINCT FROM 'object'

        OR NOT (
            NEW.response_payload ?& ARRAY[
                'total',
                'totalHits',
                'hits'
            ]
        )

        OR (
            NEW.response_payload
                - ARRAY[
                    'total',
                    'totalHits',
                    'hits'
                ]
        ) IS DISTINCT FROM '{}'::JSONB

        OR jsonb_typeof(
            NEW.response_payload->'hits'
        ) IS DISTINCT FROM 'array'

        OR jsonb_typeof(
            NEW.response_payload->'total'
        ) IS DISTINCT FROM 'number'

        OR jsonb_typeof(
            NEW.response_payload->'totalHits'
        ) IS DISTINCT FROM 'number'

        OR COALESCE(
            NEW.response_payload->>'total',
            ''
        ) !~ '^[0-9]{1,18}$'

        OR COALESCE(
            NEW.response_payload->>'totalHits',
            ''
        ) !~ '^[0-9]{1,18}$'

    THEN
        RAISE EXCEPTION
            'Invalid normalized Pixabay response';
    END IF;

    total_count :=
        (NEW.response_payload->>'total')::BIGINT;

    total_hits :=
        (NEW.response_payload->>'totalHits')::BIGINT;

    actual_count :=
        jsonb_array_length(
            NEW.response_payload->'hits'
        );

    IF total_hits > total_count

        OR actual_count > total_hits

        OR actual_count > approved.result_limit

    THEN
        RAISE EXCEPTION
            'Pixabay response count mismatch';
    END IF;


    FOR hit IN
        SELECT value

        FROM jsonb_array_elements(
            NEW.response_payload->'hits'
        )
    LOOP

        IF jsonb_typeof(hit)
                IS DISTINCT FROM 'object'

            OR NOT (
                hit ?& ARRAY[
                    'id',
                    'pageURL',
                    'type',
                    'tags',
                    'duration',
                    'user_id',
                    'user',
                    'videos'
                ]
            )

            OR (
                hit - ARRAY[
                    'id',
                    'pageURL',
                    'type',
                    'tags',
                    'duration',
                    'user_id',
                    'user',
                    'videos'
                ]
            ) IS DISTINCT FROM '{}'::JSONB

            OR jsonb_typeof(hit->'id')
                IS DISTINCT FROM 'number'

            OR COALESCE(hit->>'id', '')
                !~ '^[1-9][0-9]{0,17}$'

            OR jsonb_typeof(hit->'pageURL')
                IS DISTINCT FROM 'string'

            OR COALESCE(hit->>'pageURL', '')
                !~ '^https://pixabay[.]com/videos/[^?#[:space:]]+$'

            OR length(hit->>'pageURL') > 2048

            OR hit->>'type'
                IS DISTINCT FROM 'film'

            OR jsonb_typeof(hit->'tags')
                IS DISTINCT FROM 'string'

            OR length(hit->>'tags') > 1000

            OR jsonb_typeof(hit->'duration')
                IS DISTINCT FROM 'number'

            OR COALESCE(hit->>'duration', '')
                !~ '^[1-9][0-9]{0,5}$'

            OR jsonb_typeof(hit->'user_id')
                IS DISTINCT FROM 'number'

            OR COALESCE(hit->>'user_id', '')
                !~ '^[1-9][0-9]{0,17}$'

            OR jsonb_typeof(hit->'user')
                IS DISTINCT FROM 'string'

            OR length(btrim(hit->>'user'))
                NOT BETWEEN 1 AND 200

            OR jsonb_typeof(hit->'videos')
                IS DISTINCT FROM 'object'

            OR hit->'videos' = '{}'::JSONB

        THEN
            RAISE EXCEPTION
                'Invalid Pixabay footage candidate';
        END IF;


        FOR rendition IN

            SELECT key, value

            FROM jsonb_each(hit->'videos')

        LOOP

            IF rendition.key NOT IN (
                    'large',
                    'medium',
                    'small',
                    'tiny'
                )

                OR jsonb_typeof(rendition.value)
                    IS DISTINCT FROM 'object'

                OR NOT (
                    rendition.value ?& ARRAY[
                        'url',
                        'width',
                        'height',
                        'size'
                    ]
                )

                OR (
                    rendition.value - ARRAY[
                        'url',
                        'width',
                        'height',
                        'size'
                    ]
                ) IS DISTINCT FROM '{}'::JSONB

                OR jsonb_typeof(
                    rendition.value->'url'
                ) IS DISTINCT FROM 'string'

                OR COALESCE(
                    rendition.value->>'url',
                    ''
                ) !~ '^https://cdn[.]pixabay[.]com/video/[^?#[:space:]]+[.]mp4$'

                OR length(
                    rendition.value->>'url'
                ) > 2048

                OR jsonb_typeof(
                    rendition.value->'width'
                ) IS DISTINCT FROM 'number'

                OR COALESCE(
                    rendition.value->>'width',
                    ''
                ) !~ '^[1-9][0-9]{0,4}$'

                OR jsonb_typeof(
                    rendition.value->'height'
                ) IS DISTINCT FROM 'number'

                OR COALESCE(
                    rendition.value->>'height',
                    ''
                ) !~ '^[1-9][0-9]{0,4}$'

                OR jsonb_typeof(
                    rendition.value->'size'
                ) IS DISTINCT FROM 'number'

                OR COALESCE(
                    rendition.value->>'size',
                    ''
                ) !~ '^[1-9][0-9]{0,17}$'

            THEN
                RAISE EXCEPTION
                    'Invalid footage rendition metadata';
            END IF;

            IF (
                rendition.value->>'width'
            )::INTEGER > 16384

                OR (
                    rendition.value->>'height'
                )::INTEGER > 16384
            THEN
                RAISE EXCEPTION
                    'Unsupported footage dimensions';
            END IF;

        END LOOP;

    END LOOP;


    SELECT COUNT(DISTINCT h.hit->>'id')::INTEGER
    INTO unique_count

    FROM jsonb_array_elements(
        NEW.response_payload->'hits'
    ) AS h(hit);

    IF unique_count <> actual_count THEN
        RAISE EXCEPTION
            'Duplicate provider video IDs in response';
    END IF;

    RETURN NEW;

END;
$$;


CREATE TRIGGER trg_validate_media_footage_search_cache
BEFORE INSERT OR UPDATE OR DELETE
ON public.media_footage_search_cache
FOR EACH ROW
EXECUTE FUNCTION
    public.validate_media_footage_search_cache();


CREATE VIEW public.media_footage_fresh_cache
WITH (security_invoker = true)
AS

SELECT DISTINCT ON (
    search_policy_version,
    search_query
)
    id AS response_cache_id,
    source_request_id,
    provider,
    search_query,
    search_policy_version,
    response_payload,
    result_count,
    cached_at,
    expires_at

FROM public.media_footage_search_cache

WHERE cached_at <= clock_timestamp()
    AND expires_at > clock_timestamp()

ORDER BY
    search_policy_version,
    search_query,
    cached_at DESC,
    id;


CREATE VIEW public.media_footage_candidates
WITH (security_invoker = true)
AS

SELECT
    r.id AS footage_collection_run_id,
    r.storyboard_id,
    r.search_authorization_id,
    r.asset_id,

    q.id AS footage_search_request_id,
    q.request_mode,
    q.search_query,

    c.id AS response_cache_id,
    c.source_request_id,
    c.provider,
    c.cached_at,
    c.expires_at,

    h.pos::INTEGER AS candidate_position,

    (h.hit->>'id')::BIGINT
        AS provider_video_id,

    h.hit->>'pageURL'
        AS source_page_url,

    (h.hit->>'user_id')::BIGINT
        AS creator_id,

    h.hit->>'user'
        AS creator_name,

    h.hit->>'tags'
        AS source_tags,

    (h.hit->>'duration')::INTEGER
        AS duration_seconds,

    h.hit->'videos'
        AS video_renditions,

    h.hit AS candidate_snapshot,

    'https://pixabay.com/service/license-summary/'::TEXT
        AS license_reference_url,

    'pending_review'::TEXT
        AS review_status,

    'pending_verification'::TEXT
        AS licensing_status,

    FALSE AS visual_review_completed,

    FALSE AS asset_licensing_verified,

    FALSE AS download_authorized,

    FALSE AS footage_downloaded,

    FALSE AS rendering_authorized,

    FALSE AS automatic_dispatch_authorized,

    FALSE AS publication_authorized

FROM public.media_footage_collection_runs r

JOIN public.media_footage_search_requests q
    ON q.footage_collection_run_id = r.id

JOIN public.media_footage_search_cache c
    ON c.id = q.response_cache_id

CROSS JOIN LATERAL jsonb_array_elements(
    c.response_payload->'hits'
) WITH ORDINALITY AS h(hit, pos)

WHERE r.collection_mode = 'authorized_search'
    AND r.status = 'completed'
    AND q.status = 'completed';


REVOKE ALL
ON public.media_footage_fresh_cache,
   public.media_footage_candidates
FROM PUBLIC;


REVOKE EXECUTE
ON FUNCTION
    public.validate_media_footage_search_cache()
FROM PUBLIC;

COMMIT;
