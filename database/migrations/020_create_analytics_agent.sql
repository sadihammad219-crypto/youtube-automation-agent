BEGIN;

CREATE TABLE public.analytics_agent_input_snapshots (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    channel_profile_id UUID NOT NULL
        REFERENCES public.channel_profiles(id)
        ON DELETE RESTRICT,

    fixture_label TEXT NOT NULL
        CHECK (length(btrim(fixture_label)) > 0),

    snapshot_version TEXT NOT NULL
        DEFAULT 'analytics_fixture_v1'
        CHECK (snapshot_version = 'analytics_fixture_v1'),

    data_origin TEXT NOT NULL
        DEFAULT 'synthetic_test_fixture'
        CHECK (data_origin = 'synthetic_test_fixture'),

    test_only BOOLEAN NOT NULL DEFAULT TRUE
        CHECK (test_only = TRUE),

    live_data_verified BOOLEAN NOT NULL DEFAULT FALSE
        CHECK (live_data_verified = FALSE),

    period_start DATE NOT NULL,
    period_end DATE NOT NULL,

    metric_records JSONB NOT NULL,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    UNIQUE (channel_profile_id, fixture_label),

    CHECK (period_start <= period_end),

    CHECK (
        CASE
            WHEN jsonb_typeof(metric_records) = 'array'
            THEN jsonb_array_length(metric_records) BETWEEN 3 AND 20
            ELSE FALSE
        END
    )
);

CREATE INDEX idx_analytics_inputs_profile
ON public.analytics_agent_input_snapshots(
    channel_profile_id,
    created_at DESC
);

CREATE FUNCTION public.validate_analytics_input_snapshot()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
DECLARE
    rec JSONB;
    k TEXT;
    distinct_ids INTEGER;
BEGIN
    IF jsonb_typeof(NEW.metric_records)
        IS DISTINCT FROM 'array'
    THEN
        RAISE EXCEPTION 'Invalid synthetic analytics records';
    END IF;

    IF jsonb_array_length(NEW.metric_records)
        NOT BETWEEN 3 AND 20
    THEN
        RAISE EXCEPTION 'Expected 3 to 20 synthetic records';
    END IF;

    FOR rec IN
        SELECT value
        FROM jsonb_array_elements(NEW.metric_records)
    LOOP
        IF jsonb_typeof(rec) <> 'object'
            OR NOT (
                rec ?& ARRAY[
                    'fixture_id',
                    'topic_label',
                    'duration_seconds',
                    'views',
                    'watch_time_seconds',
                    'likes',
                    'comments',
                    'shares'
                ]
            )
        THEN
            RAISE EXCEPTION 'Incomplete synthetic analytics record';
        END IF;

        IF rec - ARRAY[
            'fixture_id',
            'topic_label',
            'duration_seconds',
            'views',
            'watch_time_seconds',
            'likes',
            'comments',
            'shares'
        ]::TEXT[] <> '{}'::JSONB
        THEN
            RAISE EXCEPTION 'Unexpected synthetic metric fields';
        END IF;

        IF jsonb_typeof(rec->'fixture_id') <> 'string'
            OR (rec->>'fixture_id') !~ '^FIXTURE-[0-9]{3}$'
            OR jsonb_typeof(rec->'topic_label') <> 'string'
            OR length(btrim(rec->>'topic_label')) = 0
        THEN
            RAISE EXCEPTION 'Invalid synthetic fixture identity';
        END IF;

        FOREACH k IN ARRAY ARRAY[
            'duration_seconds',
            'views',
            'watch_time_seconds',
            'likes',
            'comments',
            'shares'
        ]
        LOOP
            IF jsonb_typeof(rec->k) <> 'number'
                OR (rec->>k) !~ '^[0-9]{1,9}$'
            THEN
                RAISE EXCEPTION
                    'Invalid nonnegative integer metric: %', k;
            END IF;
        END LOOP;

        IF (rec->>'duration_seconds')::INTEGER <= 0 THEN
            RAISE EXCEPTION 'Invalid fixture duration';
        END IF;

        IF (rec->>'views')::BIGINT = 0
            AND (
                (rec->>'watch_time_seconds')::BIGINT > 0
                OR (rec->>'likes')::BIGINT > 0
                OR (rec->>'comments')::BIGINT > 0
                OR (rec->>'shares')::BIGINT > 0
            )
        THEN
            RAISE EXCEPTION 'Zero-view fixture has nonzero activity';
        END IF;
    END LOOP;

    SELECT COUNT(DISTINCT e.value->>'fixture_id')
    INTO distinct_ids
    FROM jsonb_array_elements(NEW.metric_records) e;

    IF distinct_ids <> jsonb_array_length(NEW.metric_records)
    THEN
        RAISE EXCEPTION 'Duplicate synthetic fixture identifiers';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validate_analytics_input_snapshot
BEFORE INSERT OR UPDATE
ON public.analytics_agent_input_snapshots
FOR EACH ROW
EXECUTE FUNCTION public.validate_analytics_input_snapshot();


CREATE VIEW public.analytics_agent_eligible_context
WITH (security_invoker = true)
AS

WITH eligible AS (
    SELECT
        i.id AS input_snapshot_id,
        i.channel_profile_id,
        p.niche,
        p.content_language,
        p.target_region,
        i.fixture_label,
        i.snapshot_version,
        i.period_start,
        i.period_end,
        i.data_origin,
        i.test_only,
        i.live_data_verified,
        i.metric_records,

        calculated.analysis_rows,
        calculated.metric_summary,

        jsonb_array_length(i.metric_records)
            AS record_count,

        'synthetic_test_only'::TEXT AS analysis_scope,

        FALSE AS production_analytics_authorized,
        FALSE AS growth_recommendations_authorized,
        FALSE AS automatic_dispatch_authorized,
        FALSE AS publication_authorized

    FROM public.analytics_agent_input_snapshots i

    JOIN public.channel_profiles p
        ON p.id = i.channel_profile_id

    CROSS JOIN LATERAL (
        SELECT
            jsonb_agg(
                q.rec || jsonb_build_object(
                    'interactions',
                    q.likes + q.comments + q.shares,

                    'avg_watch_seconds_per_view',
                    ROUND(
                        q.watch_time_seconds::NUMERIC /
                        NULLIF(q.views, 0),
                        2
                    ),

                    'interactions_per_100_views',
                    ROUND(
                        100.0 *
                        (q.likes + q.comments + q.shares) /
                        NULLIF(q.views, 0),
                        2
                    )
                )

                ORDER BY q.rec->>'fixture_id'
            ) AS analysis_rows,

            jsonb_build_object(
                'record_count', COUNT(*),
                'total_views', SUM(q.views),
                'total_watch_time_seconds',
                    SUM(q.watch_time_seconds),

                'total_likes', SUM(q.likes),
                'total_comments', SUM(q.comments),
                'total_shares', SUM(q.shares),

                'total_interactions',
                    SUM(q.likes + q.comments + q.shares),

                'avg_watch_seconds_per_view',
                    ROUND(
                        SUM(q.watch_time_seconds)::NUMERIC /
                        NULLIF(SUM(q.views), 0),
                        2
                    ),

                'interactions_per_100_views',
                    ROUND(
                        100.0 *
                        SUM(q.likes + q.comments + q.shares) /
                        NULLIF(SUM(q.views), 0),
                        2
                    )
            ) AS metric_summary

        FROM (
            SELECT
                e.value AS rec,
                (e.value->>'views')::BIGINT AS views,
                (e.value->>'watch_time_seconds')::BIGINT
                    AS watch_time_seconds,
                (e.value->>'likes')::BIGINT AS likes,
                (e.value->>'comments')::BIGINT AS comments,
                (e.value->>'shares')::BIGINT AS shares

            FROM jsonb_array_elements(i.metric_records) e
        ) q
    ) calculated

    WHERE i.data_origin = 'synthetic_test_fixture'
        AND i.test_only = TRUE
        AND i.live_data_verified = FALSE
        AND p.status IN ('draft', 'active')
)

SELECT
    eligible.*,
    to_jsonb(eligible) AS context_snapshot

FROM eligible;


CREATE TABLE public.analytics_agent_runs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    input_snapshot_id UUID NOT NULL
        REFERENCES public.analytics_agent_input_snapshots(id)
        ON DELETE RESTRICT,

    channel_profile_id UUID NOT NULL
        REFERENCES public.channel_profiles(id)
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
        DEFAULT 'analytics_agent_v1'
        CHECK (prompt_version = 'analytics_agent_v1'),

    response_id TEXT,
    prompt_tokens INTEGER CHECK (prompt_tokens >= 0),
    completion_tokens INTEGER CHECK (completion_tokens >= 0),
    total_tokens INTEGER CHECK (total_tokens >= 0),

    status TEXT NOT NULL DEFAULT 'running'
        CHECK (status IN ('running', 'completed', 'failed')),

    failed_stage TEXT,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMPTZ,
    failed_at TIMESTAMPTZ,

    CHECK (
        jsonb_typeof(context_snapshot) = 'object'
        AND context_snapshot @> '{
            "data_origin": "synthetic_test_fixture",
            "analysis_scope": "synthetic_test_only",
            "test_only": true,
            "live_data_verified": false,
            "production_analytics_authorized": false,
            "growth_recommendations_authorized": false,
            "automatic_dispatch_authorized": false,
            "publication_authorized": false
        }'::JSONB
    ),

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

CREATE INDEX idx_analytics_agent_runs_input
ON public.analytics_agent_runs(
    input_snapshot_id,
    created_at DESC
);

CREATE TABLE public.analytics_agent_reports (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    analytics_agent_run_id UUID NOT NULL UNIQUE
        REFERENCES public.analytics_agent_runs(id)
        ON DELETE RESTRICT,

    report_version TEXT NOT NULL
        DEFAULT 'analytics_agent_v1'
        CHECK (report_version = 'analytics_agent_v1'),

    analysis_scope TEXT NOT NULL
        DEFAULT 'synthetic_test_only'
        CHECK (analysis_scope = 'synthetic_test_only'),

    report_payload JSONB NOT NULL,

    record_count INTEGER NOT NULL
        CHECK (record_count BETWEEN 3 AND 20),

    finding_count INTEGER NOT NULL
        CHECK (finding_count BETWEEN 1 AND 6),

    recommendation_count INTEGER NOT NULL
        CHECK (recommendation_count BETWEEN 1 AND 6),

    review_status TEXT NOT NULL DEFAULT 'pending_review'
        CHECK (review_status = 'pending_review'),

    test_only BOOLEAN NOT NULL DEFAULT TRUE
        CHECK (test_only = TRUE),

    live_data_verified BOOLEAN NOT NULL DEFAULT FALSE
        CHECK (live_data_verified = FALSE),

    production_analytics_authorized BOOLEAN NOT NULL DEFAULT FALSE
        CHECK (production_analytics_authorized = FALSE),

    growth_recommendations_authorized BOOLEAN NOT NULL DEFAULT FALSE
        CHECK (growth_recommendations_authorized = FALSE),

    automatic_dispatch_authorized BOOLEAN NOT NULL DEFAULT FALSE
        CHECK (automatic_dispatch_authorized = FALSE),

    publication_authorized BOOLEAN NOT NULL DEFAULT FALSE
        CHECK (publication_authorized = FALSE),

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CHECK (
        jsonb_typeof(report_payload) = 'object'
        AND report_payload @> '{
            "agent_code": "AGT-07",
            "report_version": "analytics_agent_v1",
            "analysis_status": "unverified_test_draft",
            "analysis_scope": "synthetic_test_only",
            "data_origin": "synthetic_test_fixture",
            "test_only": true,
            "live_data_verified": false,
            "human_review_required": true,
            "review_status": "pending_review",
            "production_analytics_authorized": false,
            "growth_recommendations_authorized": false,
            "automatic_dispatch_authorized": false,
            "publication_authorized": false
        }'::JSONB
    )
);

CREATE INDEX idx_analytics_agent_reports_review
ON public.analytics_agent_reports(
    review_status,
    created_at DESC
);


CREATE FUNCTION public.validate_analytics_agent_run()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN

        IF NEW.status <> 'running' THEN
            RAISE EXCEPTION
                'Analytics run must begin in running state';
        END IF;

    ELSE

        IF OLD.status <> 'running'
            OR NEW.status NOT IN ('completed', 'failed')
        THEN
            RAISE EXCEPTION
                'Invalid analytics run status transition';
        END IF;

        IF ROW(
            NEW.id,
            NEW.input_snapshot_id,
            NEW.channel_profile_id,
            NEW.context_snapshot,
            NEW.n8n_execution_id,
            NEW.provider,
            NEW.model_id,
            NEW.prompt_version,
            NEW.created_at
        ) IS DISTINCT FROM ROW(
            OLD.id,
            OLD.input_snapshot_id,
            OLD.channel_profile_id,
            OLD.context_snapshot,
            OLD.n8n_execution_id,
            OLD.provider,
            OLD.model_id,
            OLD.prompt_version,
            OLD.created_at
        ) THEN
            RAISE EXCEPTION
                'Analytics run identity or snapshot changed';
        END IF;

    END IF;

    IF NEW.status <> 'failed'
        AND NOT EXISTS (
            SELECT 1
            FROM public.analytics_agent_eligible_context c
            WHERE c.input_snapshot_id = NEW.input_snapshot_id
                AND c.channel_profile_id = NEW.channel_profile_id
                AND c.context_snapshot = NEW.context_snapshot
                AND c.test_only = TRUE
                AND c.live_data_verified = FALSE
        )
    THEN
        RAISE EXCEPTION
            'Analytics test context or snapshot mismatch';
    END IF;

    IF NEW.status = 'completed'
        AND NOT EXISTS (
            SELECT 1
            FROM public.analytics_agent_reports a
            WHERE a.analytics_agent_run_id = NEW.id
                AND a.review_status = 'pending_review'
                AND a.test_only = TRUE
                AND a.live_data_verified = FALSE
                AND a.production_analytics_authorized = FALSE
                AND a.growth_recommendations_authorized = FALSE
                AND a.publication_authorized = FALSE
        )
    THEN
        RAISE EXCEPTION
            'Persisted test report required before completion';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validate_analytics_agent_run
BEFORE INSERT OR UPDATE
ON public.analytics_agent_runs
FOR EACH ROW
EXECUTE FUNCTION public.validate_analytics_agent_run();


CREATE FUNCTION public.validate_analytics_agent_report()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
DECLARE
    ctx JSONB;
    payload JSONB := NEW.report_payload;
    distinct_findings INTEGER;
BEGIN
    SELECT r.context_snapshot
    INTO ctx

    FROM public.analytics_agent_runs r

    JOIN public.analytics_agent_eligible_context c
        ON c.input_snapshot_id = r.input_snapshot_id
        AND c.channel_profile_id = r.channel_profile_id
        AND c.context_snapshot = r.context_snapshot

    WHERE r.id = NEW.analytics_agent_run_id
        AND r.status = 'running';

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Eligible running analytics context not found';
    END IF;

    IF payload->>'analytics_agent_run_id'
        IS DISTINCT FROM NEW.analytics_agent_run_id::TEXT
    THEN
        RAISE EXCEPTION 'Analytics run linkage mismatch';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM unnest(ARRAY[
            'input_snapshot_id',
            'channel_profile_id',
            'fixture_label',
            'snapshot_version',
            'period_start',
            'period_end',
            'data_origin',
            'analysis_scope',
            'metric_records',
            'analysis_rows',
            'metric_summary',
            'record_count'
        ]) AS k(key_name)

        WHERE payload->k.key_name
            IS DISTINCT FROM ctx->k.key_name
    ) THEN
        RAISE EXCEPTION
            'Synthetic analytics evidence or calculation mismatch';
    END IF;

    IF NEW.record_count <> (ctx->>'record_count')::INTEGER
    THEN
        RAISE EXCEPTION 'Analytics record count mismatch';
    END IF;

    IF jsonb_typeof(payload->'findings')
        IS DISTINCT FROM 'array'

        OR jsonb_typeof(payload->'recommendations')
            IS DISTINCT FROM 'array'
    THEN
        RAISE EXCEPTION 'Invalid analytics report arrays';
    END IF;

    IF jsonb_array_length(payload->'findings')
        <> NEW.finding_count

        OR jsonb_array_length(payload->'recommendations')
            <> NEW.recommendation_count
    THEN
        RAISE EXCEPTION 'Analytics report count mismatch';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM jsonb_array_elements(payload->'findings') AS f(item)

        WHERE COALESCE(f.item->>'finding_id', '')
            !~ '^F[1-6]$'

            OR jsonb_typeof(f.item->'fixture_ids')
                IS DISTINCT FROM 'array'

            OR COALESCE(f.item->>'metric_key', '') NOT IN (
                'views',
                'watch_time_seconds',
                'likes',
                'comments',
                'shares',
                'interactions',
                'avg_watch_seconds_per_view',
                'interactions_per_100_views'
            )
    ) THEN
        RAISE EXCEPTION 'Invalid analytics finding';
    END IF;

    SELECT COUNT(DISTINCT f.item->>'finding_id')
    INTO distinct_findings
    FROM jsonb_array_elements(payload->'findings') AS f(item);

    IF distinct_findings <> NEW.finding_count THEN
        RAISE EXCEPTION 'Duplicate analytics finding identifiers';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM jsonb_array_elements(payload->'findings') AS f(item)
        WHERE jsonb_array_length(f.item->'fixture_ids') = 0
    ) THEN
        RAISE EXCEPTION 'Finding requires fixture references';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM jsonb_array_elements(payload->'findings') AS f(item)

        CROSS JOIN LATERAL jsonb_array_elements_text(
            f.item->'fixture_ids'
        ) AS ref(fixture_id)

        WHERE NOT EXISTS (
            SELECT 1
            FROM jsonb_array_elements(ctx->'metric_records') AS m(record)
            WHERE m.record->>'fixture_id' = ref.fixture_id
        )
    ) THEN
        RAISE EXCEPTION 'Unknown synthetic fixture reference';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validate_analytics_agent_report
BEFORE INSERT
ON public.analytics_agent_reports
FOR EACH ROW
EXECUTE FUNCTION public.validate_analytics_agent_report();

REVOKE ALL
ON public.analytics_agent_input_snapshots,
   public.analytics_agent_eligible_context,
   public.analytics_agent_runs,
   public.analytics_agent_reports
FROM PUBLIC;

REVOKE EXECUTE
ON FUNCTION public.validate_analytics_input_snapshot(),
   public.validate_analytics_agent_run(),
   public.validate_analytics_agent_report()
FROM PUBLIC;

COMMIT;
