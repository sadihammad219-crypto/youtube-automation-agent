BEGIN;

ALTER TABLE public.keyword_research_runs
    ADD COLUMN IF NOT EXISTS status TEXT
        NOT NULL DEFAULT 'completed'
        CHECK (status IN ('running', 'completed', 'failed'));

ALTER TABLE public.keyword_research_runs
    ADD COLUMN IF NOT EXISTS failed_stage TEXT;

ALTER TABLE public.keyword_research_runs
    ADD COLUMN IF NOT EXISTS completed_at TIMESTAMPTZ;

UPDATE public.keyword_research_runs
SET completed_at = created_at
WHERE status = 'completed'
  AND completed_at IS NULL;

ALTER TABLE public.keyword_research_runs
    ALTER COLUMN status SET DEFAULT 'running';

COMMIT;
