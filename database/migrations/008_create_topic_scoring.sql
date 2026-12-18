BEGIN;

CREATE TABLE IF NOT EXISTS public.topic_candidates (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    channel_profile_id UUID NOT NULL
        REFERENCES public.channel_profiles(id)
        ON DELETE RESTRICT,

    topic_title TEXT NOT NULL
        CHECK (length(btrim(topic_title)) > 0),

    content_angle TEXT NOT NULL,

    content_format TEXT NOT NULL
        CHECK (content_format IN ('long_form', 'shorts', 'live')),

    source_type TEXT NOT NULL DEFAULT 'manual_editorial'
        CHECK (source_type IN (
            'manual_editorial', 'independent_research'
        )),

    source_reference TEXT,

    niche_relevance SMALLINT NOT NULL
        CHECK (niche_relevance BETWEEN 1 AND 5),

    audience_suitability SMALLINT NOT NULL
        CHECK (audience_suitability BETWEEN 1 AND 5),

    originality SMALLINT NOT NULL
        CHECK (originality BETWEEN 1 AND 5),

    educational_value SMALLINT NOT NULL
        CHECK (educational_value BETWEEN 1 AND 5),

    production_feasibility SMALLINT NOT NULL
        CHECK (production_feasibility BETWEEN 1 AND 5),

    assessment_notes TEXT NOT NULL,

    enabled BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_topic_candidates_title
ON public.topic_candidates(
    channel_profile_id, lower(btrim(topic_title))
);

CREATE TABLE IF NOT EXISTS public.topic_scoring_runs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    channel_profile_id UUID NOT NULL
        REFERENCES public.channel_profiles(id)
        ON DELETE RESTRICT,

    n8n_execution_id TEXT,

    max_candidates SMALLINT NOT NULL DEFAULT 20
        CHECK (max_candidates BETWEEN 1 AND 100),

    rubric_version TEXT NOT NULL DEFAULT 'editorial_v1',

    score_weights JSONB NOT NULL DEFAULT
        '{"niche_relevance":25,
          "audience_suitability":25,
          "originality":20,
          "educational_value":20,
          "production_feasibility":10}'::jsonb,

    status TEXT NOT NULL DEFAULT 'running'
        CHECK (status IN ('running', 'completed', 'failed')),

    failed_stage TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMPTZ,
    failed_at TIMESTAMPTZ
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_topic_scoring_execution
ON public.topic_scoring_runs(n8n_execution_id)
WHERE n8n_execution_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_topic_scoring_profile
ON public.topic_scoring_runs(
    channel_profile_id, created_at DESC
);

CREATE TABLE IF NOT EXISTS public.topic_scores (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    scoring_run_id UUID NOT NULL
        REFERENCES public.topic_scoring_runs(id)
        ON DELETE CASCADE,

    topic_candidate_id UUID NOT NULL
        REFERENCES public.topic_candidates(id)
        ON DELETE RESTRICT,

    topic_title TEXT NOT NULL,
    content_angle TEXT NOT NULL,
    content_format TEXT NOT NULL,

    niche_relevance SMALLINT NOT NULL
        CHECK (niche_relevance BETWEEN 1 AND 5),

    audience_suitability SMALLINT NOT NULL
        CHECK (audience_suitability BETWEEN 1 AND 5),

    originality SMALLINT NOT NULL
        CHECK (originality BETWEEN 1 AND 5),

    educational_value SMALLINT NOT NULL
        CHECK (educational_value BETWEEN 1 AND 5),

    production_feasibility SMALLINT NOT NULL
        CHECK (production_feasibility BETWEEN 1 AND 5),

    assessment_notes TEXT NOT NULL,

    total_score NUMERIC(6,2) NOT NULL
        CHECK (total_score BETWEEN 0 AND 100),

    rank_position INTEGER NOT NULL
        CHECK (rank_position > 0),

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    UNIQUE (scoring_run_id, topic_candidate_id),
    UNIQUE (scoring_run_id, rank_position)
);

COMMIT;
