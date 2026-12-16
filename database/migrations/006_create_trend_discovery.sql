BEGIN;

CREATE TABLE IF NOT EXISTS public.trend_discovery_runs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    channel_profile_id UUID
        REFERENCES public.channel_profiles(id)
        ON DELETE SET NULL,

    n8n_execution_id TEXT,

    search_query TEXT NOT NULL
        CHECK (length(btrim(search_query)) > 0),

    region_code CHAR(2) NOT NULL
        CHECK (region_code ~ '^[A-Z]{2}$'),

    relevance_language TEXT NOT NULL DEFAULT 'en',

    lookback_days SMALLINT NOT NULL DEFAULT 7
        CHECK (lookback_days BETWEEN 1 AND 90),

    max_results SMALLINT NOT NULL DEFAULT 25
        CHECK (max_results BETWEEN 1 AND 50),

    total_results_estimate INTEGER
        CHECK (
            total_results_estimate IS NULL
            OR total_results_estimate >= 0
        ),

    status TEXT NOT NULL DEFAULT 'running'
        CHECK (status IN ('running', 'completed', 'failed')),

    failed_stage TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMPTZ,
    failed_at TIMESTAMPTZ
);

CREATE UNIQUE INDEX IF NOT EXISTS
    uq_trend_discovery_runs_execution
ON public.trend_discovery_runs(n8n_execution_id)
WHERE n8n_execution_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS
    idx_trend_runs_profile_created
ON public.trend_discovery_runs(
    channel_profile_id,
    created_at DESC
);

CREATE TABLE IF NOT EXISTS public.trend_video_snapshots (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    trend_run_id UUID NOT NULL
        REFERENCES public.trend_discovery_runs(id)
        ON DELETE CASCADE,

    video_id TEXT NOT NULL,
    channel_id TEXT,
    channel_title TEXT,

    title TEXT NOT NULL,
    description TEXT,
    published_at TIMESTAMPTZ,

    duration_iso8601 TEXT,
    duration_seconds INTEGER,

    view_count BIGINT,
    like_count BIGINT,
    comment_count BIGINT,

    tags TEXT[] NOT NULL DEFAULT '{}',

    category_id TEXT,
    default_language TEXT,
    audio_language TEXT,

    caption_available BOOLEAN NOT NULL DEFAULT FALSE,
    definition TEXT,
    thumbnail_url TEXT,

    lifetime_avg_views_per_hour NUMERIC(18,2),
    engagement_rate_percent NUMERIC(10,5),

    snapshot_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT uq_trend_video_per_run
        UNIQUE (trend_run_id, video_id),

    CHECK (view_count IS NULL OR view_count >= 0),
    CHECK (like_count IS NULL OR like_count >= 0),
    CHECK (comment_count IS NULL OR comment_count >= 0),
    CHECK (
        duration_seconds IS NULL
        OR duration_seconds >= 0
    )
);

CREATE INDEX IF NOT EXISTS
    idx_trend_video_snapshots_video_time
ON public.trend_video_snapshots(
    video_id,
    snapshot_at DESC
);

CREATE TABLE IF NOT EXISTS public.trend_topic_signals (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    trend_run_id UUID NOT NULL
        REFERENCES public.trend_discovery_runs(id)
        ON DELETE CASCADE,

    topic_term TEXT NOT NULL,
    normalized_term TEXT NOT NULL,

    source_type TEXT NOT NULL DEFAULT 'youtube_tag'
        CHECK (source_type IN ('youtube_tag', 'title_phrase')),

    video_count INTEGER NOT NULL
        CHECK (video_count > 0),

    total_views BIGINT NOT NULL DEFAULT 0,

    avg_lifetime_views_per_hour NUMERIC(18,2),
    avg_engagement_rate_percent NUMERIC(10,5),

    evidence_video_ids TEXT[] NOT NULL DEFAULT '{}',

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT uq_trend_topic_per_run
        UNIQUE (trend_run_id, normalized_term, source_type)
);

CREATE INDEX IF NOT EXISTS
    idx_trend_topic_signals_run_count
ON public.trend_topic_signals(
    trend_run_id,
    video_count DESC
);

COMMIT;
