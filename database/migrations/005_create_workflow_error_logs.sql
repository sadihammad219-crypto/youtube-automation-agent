BEGIN;

CREATE TABLE IF NOT EXISTS public.workflow_error_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    n8n_execution_id TEXT,
    workflow_id TEXT,
    workflow_name TEXT NOT NULL,

    failed_node TEXT,
    error_name TEXT,
    error_message TEXT NOT NULL,

    execution_url TEXT,
    retry_of TEXT,
    execution_mode TEXT,

    recorded_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE UNIQUE INDEX IF NOT EXISTS
    uq_workflow_error_logs_execution_id
ON public.workflow_error_logs(n8n_execution_id)
WHERE n8n_execution_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS
    idx_workflow_error_logs_workflow_recorded
ON public.workflow_error_logs(workflow_id, recorded_at DESC);

COMMIT;
