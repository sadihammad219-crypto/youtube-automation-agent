BEGIN;

CREATE TABLE IF NOT EXISTS public.competitor_channels (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    channel_profile_id UUID NOT NULL
        REFERENCES public.channel_profiles(id)
        ON DELETE CASCADE,

    youtube_channel_id TEXT NOT NULL
        CHECK (youtube_channel_id ~ '^UC[A-Za-z0-9_-]{22}$'),

    channel_name TEXT NOT NULL,
    notes TEXT,
    enabled BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    UNIQUE (channel_profile_id, youtube_channel_id)
);

CREATE TABLE IF NOT EXISTS public.competitor_analysis_runs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    channel_profile_id UUID NOT NULL
        REFERENCES public.channel_profiles(id)
        ON DELETE RESTRICT,

    n8n_execution_id TEXT,

    max_competitors SMALLINT NOT NULL DEFAULT 5
        CHECK (max_competitors BETWEEN 1 AND 20),

    max_videos_per_channel SMALLINT NOT NULL DEFAULT 10
        CHECK (max_videos_per_channel BETWEEN 1 AND 50),

    status TEXT NOT NULL DEFAULT 'running'
        CHECK (status IN ('running', 'completed', 'failed')),

    failed_stage TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMPTZ,
    failed_at TIMESTAMPTZ
);

CREATE UNIQUE INDEX IF NOT EXISTS
    uq_competitor_runs_execution
ON public.competitor_analysis_runs(n8n_execution_id)
WHERE n8n_execution_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS
    idx_competitor_runs_profile_created
ON public.competitor_analysis_runs(
    channel_profile_id, created_at DESC
);

CREATE TABLE IF NOT EXISTS public.competitor_channel_snapshots (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    competitor_run_id UUID NOT NULL
        REFERENCES public.competitor_analysis_runs(id)
        ON DELETE CASCADE,

    competitor_channel_id UUID NOT NULL
        REFERENCES public.competitor_channels(id)
        ON DELETE RESTRICT,

    youtube_channel_id TEXT NOT NULL,
    channel_title TEXT NOT NULL,
    description TEXT,
    custom_url TEXT,
    country TEXT,
    published_at TIMESTAMPTZ,
    uploads_playlist_id TEXT,

    subscriber_count BIGINT
        CHECK (subscriber_count >= 0),

    hidden_subscriber_count BOOLEAN,

    total_view_count BIGINT
        CHECK (total_view_count >= 0),

    video_count BIGINT
        CHECK (video_count >= 0),

    thumbnail_url TEXT,
    snapshot_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    UNIQUE (competitor_run_id, competitor_channel_id)
);

CREATE INDEX IF NOT EXISTS
    idx_competitor_channel_snapshots_time
ON public.competitor_channel_snapshots(
    youtube_channel_id, snapshot_at DESC
);

CREATE TABLE IF NOT EXISTS public.competitor_video_snapshots (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    channel_snapshot_id UUID NOT NULL
        REFERENCES public.competitor_channel_snapshots(id)
        ON DELETE CASCADE,

    video_id TEXT NOT NULL,
    title TEXT NOT NULL,
    description TEXT,
    published_at TIMESTAMPTZ,

    duration_iso8601 TEXT,
    duration_seconds INTEGER
        CHECK (duration_seconds >= 0),

    view_count BIGINT
        CHECK (view_count >= 0),

    like_count BIGINT
        CHECK (like_count >= 0),

    comment_count BIGINT
        CHECK (comment_count >= 0),

    tags TEXT[] NOT NULL DEFAULT '{}',
    category_id TEXT,
    default_language TEXT,
    audio_language TEXT,
    thumbnail_url TEXT,

    snapshot_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    UNIQUE (channel_snapshot_id, video_id)
);

CREATE INDEX IF NOT EXISTS
    idx_competitor_video_snapshots_time
ON public.competitor_video_snapshots(
    video_id, snapshot_at DESC
);

COMMIT;
