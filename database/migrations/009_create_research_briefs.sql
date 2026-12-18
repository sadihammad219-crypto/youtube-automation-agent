BEGIN;

CREATE TABLE IF NOT EXISTS public.topic_research_sources (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    topic_candidate_id UUID NOT NULL
        REFERENCES public.topic_candidates(id)
        ON DELETE RESTRICT,

    source_title TEXT NOT NULL
        CHECK (length(btrim(source_title)) > 0),

    source_url TEXT NOT NULL
        CHECK (source_url ~ '^https://[^[:space:]]+$'),

    publisher TEXT NOT NULL
        CHECK (length(btrim(publisher)) > 0),

    source_type TEXT NOT NULL
        CHECK (source_type IN (
            'research_paper',
            'official_documentation',
            'article',
            'other'
        )),

    claim_text TEXT NOT NULL
        CHECK (length(btrim(claim_text)) > 0),

    evidence_summary TEXT NOT NULL
        CHECK (length(btrim(evidence_summary)) > 0),

    limitations TEXT,

    reviewed_at TIMESTAMPTZ NOT NULL,

    enabled BOOLEAN NOT NULL DEFAULT TRUE,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    UNIQUE (topic_candidate_id, source_url, claim_text)
);

CREATE INDEX IF NOT EXISTS idx_topic_research_sources_candidate
ON public.topic_research_sources(
    topic_candidate_id, enabled
);

CREATE TABLE IF NOT EXISTS public.research_brief_runs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    topic_score_id UUID NOT NULL
        REFERENCES public.topic_scores(id)
        ON DELETE RESTRICT,

    n8n_execution_id TEXT,

    brief_version TEXT NOT NULL DEFAULT 'research_v1',

    max_evidence SMALLINT NOT NULL DEFAULT 10
        CHECK (max_evidence BETWEEN 2 AND 50),

    status TEXT NOT NULL DEFAULT 'running'
        CHECK (status IN ('running', 'completed', 'failed')),

    failed_stage TEXT,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMPTZ,
    failed_at TIMESTAMPTZ
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_research_brief_execution
ON public.research_brief_runs(n8n_execution_id)
WHERE n8n_execution_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_research_brief_runs_topic
ON public.research_brief_runs(
    topic_score_id, created_at DESC
);

CREATE TABLE IF NOT EXISTS public.research_briefs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    brief_run_id UUID NOT NULL UNIQUE
        REFERENCES public.research_brief_runs(id)
        ON DELETE CASCADE,

    brief_payload JSONB NOT NULL
        CHECK (jsonb_typeof(brief_payload) = 'object'),

    evidence_count INTEGER NOT NULL
        CHECK (evidence_count >= 2),

    review_status TEXT NOT NULL DEFAULT 'pending_review'
        CHECK (review_status IN (
            'pending_review', 'reviewed', 'rejected'
        )),

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CHECK (
        CASE
            WHEN jsonb_typeof(brief_payload->'evidence') = 'array'
            THEN jsonb_array_length(
                brief_payload->'evidence'
            ) = evidence_count
            ELSE FALSE
        END
    )
);

COMMIT;
