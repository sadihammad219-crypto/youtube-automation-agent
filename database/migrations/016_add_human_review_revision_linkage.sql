BEGIN;

ALTER TABLE public.script_revision_runs

ADD COLUMN IF NOT EXISTS
    input_script_revision_id UUID,

ADD COLUMN IF NOT EXISTS
    human_review_id UUID,

ADD COLUMN IF NOT EXISTS
    human_review_decision TEXT;

ALTER TABLE public.script_revision_runs

ADD CONSTRAINT fk_revision_input_script_revision

FOREIGN KEY (
    input_script_revision_id,
    scriptwriter_script_id
)

REFERENCES public.script_revisions(
    id,
    scriptwriter_script_id
)

ON DELETE RESTRICT;

ALTER TABLE public.script_revision_runs

ADD CONSTRAINT fk_revision_human_review

FOREIGN KEY (
    human_review_id,
    human_review_decision
)

REFERENCES public.script_fact_check_reviews(
    id,
    decision
)

ON DELETE RESTRICT;

ALTER TABLE public.script_revision_runs

ADD CONSTRAINT chk_revision_input_review_linkage

CHECK (
    (
        input_version = 1

        AND input_script_revision_id IS NULL

        AND human_review_id IS NULL

        AND human_review_decision IS NULL
    )

    OR

    (
        input_version >= 2

        AND input_script_revision_id IS NOT NULL

        AND human_review_id IS NOT NULL

        AND human_review_decision
            IS NOT DISTINCT FROM 'revision_required'
    )
);

CREATE INDEX IF NOT EXISTS
    idx_script_revision_runs_input_revision
ON public.script_revision_runs(
    input_script_revision_id
)
WHERE input_script_revision_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS
    idx_script_revision_runs_human_review
ON public.script_revision_runs(
    human_review_id
)
WHERE human_review_id IS NOT NULL;

CREATE OR REPLACE FUNCTION
    public.validate_human_review_revision_input()

RETURNS TRIGGER

LANGUAGE plpgsql

SET search_path = pg_catalog, public

AS $$
BEGIN

    -- Preserve revision input identity after run creation.

    IF TG_OP = 'UPDATE' THEN

        IF NEW.scriptwriter_script_id
                IS DISTINCT FROM OLD.scriptwriter_script_id

            OR NEW.input_version
                IS DISTINCT FROM OLD.input_version

            OR NEW.input_script_snapshot
                IS DISTINCT FROM OLD.input_script_snapshot

            OR NEW.input_script_revision_id
                IS DISTINCT FROM OLD.input_script_revision_id

            OR NEW.human_review_id
                IS DISTINCT FROM OLD.human_review_id

            OR NEW.human_review_decision
                IS DISTINCT FROM OLD.human_review_decision

        THEN

            RAISE EXCEPTION
                'Revision input identity cannot be modified';

        END IF;

        RETURN NEW;

    END IF;

    -- Initial V1-to-V2 revision remains supported.

    IF NEW.input_version = 1 THEN

        RETURN NEW;

    END IF;

    -- Later revisions require matching human review.

    IF NOT EXISTS (

        SELECT 1

        FROM public.script_revisions v

        JOIN public.script_revision_runs rr

            ON rr.id = v.revision_run_id

        JOIN public.script_fact_check_reviews h

            ON h.id = NEW.human_review_id

        WHERE v.id = NEW.input_script_revision_id

            AND v.scriptwriter_script_id
                = NEW.scriptwriter_script_id

            AND v.version_number
                = NEW.input_version

            AND rr.status = 'completed'

            AND v.review_status = 'pending_review'

            AND v.publication_authorized = FALSE

            AND h.scriptwriter_script_id
                = NEW.scriptwriter_script_id

            AND h.script_revision_id
                = NEW.input_script_revision_id

            AND h.script_version_number
                = NEW.input_version

            AND h.decision = 'revision_required'

            AND NEW.human_review_decision
                = h.decision

            AND h.script_payload_snapshot
                = v.script_payload

            AND NEW.input_script_snapshot
                = v.script_payload

            AND jsonb_array_length(
                h.review_payload->'required_changes'
            ) > 0

    ) THEN

        RAISE EXCEPTION
            'Revision requires a matching human review and input snapshot';

    END IF;

    -- Reject revisions from a superseded input version.

    IF EXISTS (

        SELECT 1

        FROM public.script_revisions v

        WHERE v.scriptwriter_script_id
            = NEW.scriptwriter_script_id

        AND v.version_number > NEW.input_version

    ) THEN

        RAISE EXCEPTION
            'Cannot revise a superseded script version';

    END IF;

    RETURN NEW;

END;
$$;

CREATE TRIGGER trg_validate_human_review_revision_input

BEFORE INSERT OR UPDATE OF
    scriptwriter_script_id,
    input_version,
    input_script_snapshot,
    input_script_revision_id,
    human_review_id,
    human_review_decision

ON public.script_revision_runs

FOR EACH ROW

EXECUTE FUNCTION
    public.validate_human_review_revision_input();

COMMIT;
