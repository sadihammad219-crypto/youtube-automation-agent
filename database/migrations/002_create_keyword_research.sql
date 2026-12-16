BEGIN;

CREATE TABLE IF NOT EXISTS public.keyword_research_runs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    channel_profile_id UUID
        REFERENCES public.channel_profiles(id)
        ON DELETE SET NULL,

    search_query TEXT NOT NULL
        CHECK (length(btrim(search_query)) > 0),

    region_code CHAR(2) NOT NULL
        CHECK (region_code ~ '^[A-Z]{2}$'),

    relevance_language TEXT NOT NULL DEFAULT 'en'
        CHECK (length(btrim(relevance_language)) > 0),

    search_order TEXT NOT NULL DEFAULT 'relevance'
        CHECK (
            search_order IN (
                'relevance',
                'date',
                'rating',
                'viewCount',
                'title',
                'videoCount'
            )
        ),

    max_results SMALLINT NOT NULL DEFAULT 5
        CHECK (max_results BETWEEN 1 AND 50),

    total_results_estimate INTEGER
        CHECK (
            total_results_estimate IS NULL
            OR total_results_estimate >= 0
        ),

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.keyword_video_evidence (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    research_run_id UUID NOT NULL
        REFERENCES public.keyword_research_runs(id)
        ON DELETE CASCADE,

    video_id TEXT NOT NULL
        CHECK (length(btrim(video_id)) > 0),

    channel_id TEXT,
    channel_title TEXT,

    title TEXT NOT NULL,
    description TEXT,

    published_at TIMESTAMPTZ,

    duration_iso8601 TEXT,
    duration_seconds INTEGER
        CHECK (
            duration_seconds IS NULL
            OR duration_seconds >= 0
        ),

    view_count BIGINT
        CHECK (view_count IS NULL OR view_count >= 0),

    like_count BIGINT
        CHECK (like_count IS NULL OR like_count >= 0),

    comment_count BIGINT
        CHECK (comment_count IS NULL OR comment_count >= 0),

    tags TEXT[] NOT NULL DEFAULT '{}',

    category_id TEXT,
    default_language TEXT,
    audio_language TEXT,

    caption_available BOOLEAN NOT NULL DEFAULT FALSE,
    definition TEXT,

    thumbnail_url TEXT,

    fetched_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT uq_keyword_video_per_run
        UNIQUE (research_run_id, video_id)
);

CREATE INDEX IF NOT EXISTS idx_keyword_runs_profile_created
    ON public.keyword_research_runs (
        channel_profile_id,
        created_at DESC
    );

CREATE INDEX IF NOT EXISTS idx_keyword_evidence_video_id
    ON public.keyword_video_evidence(video_id);

COMMIT;
