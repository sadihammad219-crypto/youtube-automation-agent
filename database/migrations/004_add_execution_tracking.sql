BEGIN;

ALTER TABLE public.keyword_research_runs
    ADD COLUMN IF NOT EXISTS n8n_execution_id TEXT;

ALTER TABLE public.keyword_research_runs
    ADD COLUMN IF NOT EXISTS failed_at TIMESTAMPTZ;

CREATE UNIQUE INDEX IF NOT EXISTS
    uq_keyword_research_runs_n8n_execution_id
ON public.keyword_research_runs(n8n_execution_id)
WHERE n8n_execution_id IS NOT NULL;

COMMIT;
