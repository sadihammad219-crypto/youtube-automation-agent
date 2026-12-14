BEGIN;

CREATE TABLE IF NOT EXISTS channel_profiles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    profile_name TEXT NOT NULL,
    youtube_channel_id TEXT UNIQUE,

    niche TEXT NOT NULL,
    sub_niches TEXT[] NOT NULL DEFAULT '{}',
    target_audience TEXT NOT NULL,

    content_language TEXT NOT NULL,
    target_region CHAR(2),

    content_formats TEXT[] NOT NULL
        CHECK (
            cardinality(content_formats) > 0
            AND content_formats <@ ARRAY['long_form', 'shorts', 'live']::TEXT[]
        ),

    brand_voice TEXT,
    content_goals TEXT[] NOT NULL DEFAULT '{}',
    excluded_topics TEXT[] NOT NULL DEFAULT '{}',

    publishing_frequency_per_week SMALLINT
        CHECK (
            publishing_frequency_per_week IS NULL
            OR publishing_frequency_per_week BETWEEN 1 AND 50
        ),

    status TEXT NOT NULL DEFAULT 'draft'
        CHECK (status IN ('draft', 'active', 'archived')),

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CHECK (
        target_region IS NULL
        OR target_region ~ '^[A-Z]{2}$'
    )
);

CREATE INDEX IF NOT EXISTS idx_channel_profiles_niche
    ON channel_profiles(niche);

CREATE INDEX IF NOT EXISTS idx_channel_profiles_status
    ON channel_profiles(status);

COMMIT;
