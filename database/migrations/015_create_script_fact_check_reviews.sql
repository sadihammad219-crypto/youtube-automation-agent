BEGIN;

CREATE TABLE IF NOT EXISTS public.script_fact_check_reviews (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    scriptwriter_script_id UUID NOT NULL
        REFERENCES public.scriptwriter_agent_scripts(id)
        ON DELETE RESTRICT,

    script_revision_id UUID,

    script_version_number INTEGER NOT NULL
        CHECK (script_version_number >= 1),

    script_payload_snapshot JSONB NOT NULL
        CHECK (jsonb_typeof(script_payload_snapshot) = 'object'),

    reviewer_identifier TEXT NOT NULL
        CHECK (length(btrim(reviewer_identifier)) > 0),

    decision TEXT NOT NULL
        CHECK (
            decision IN (
                'approved',
                'revision_required',
                'additional_research_required',
                'rejected'
            )
        ),

    review_notes TEXT NOT NULL
        CHECK (length(btrim(review_notes)) > 0),

    review_version TEXT NOT NULL
        DEFAULT 'human_fact_check_v1',

    review_payload JSONB NOT NULL,

    reviewed_report_count INTEGER NOT NULL
        CHECK (reviewed_report_count > 0),

    reviewed_at TIMESTAMPTZ NOT NULL
        DEFAULT NOW(),

    CONSTRAINT fk_human_review_script_revision
        FOREIGN KEY (
            script_revision_id,
            scriptwriter_script_id
        )
        REFERENCES public.script_revisions(
            id,
            scriptwriter_script_id
        )
        ON DELETE RESTRICT,

    CONSTRAINT uq_human_review_script_version
        UNIQUE (
            scriptwriter_script_id,
            script_version_number
        ),

    UNIQUE (id, decision),

    CHECK (
        (
            script_version_number = 1
            AND script_revision_id IS NULL
        )
        OR (
            script_version_number >= 2
            AND script_revision_id IS NOT NULL
        )
    ),

    CHECK (
        jsonb_typeof(review_payload)
            IS NOT DISTINCT FROM 'object'
        AND jsonb_typeof(
            review_payload->'source_assessments'
        ) IS NOT DISTINCT FROM 'array'
        AND jsonb_typeof(
            review_payload->'finding_resolutions'
        ) IS NOT DISTINCT FROM 'array'
        AND jsonb_typeof(
            review_payload->'required_changes'
        ) IS NOT DISTINCT FROM 'array'
    ),

    CHECK (
        jsonb_array_length(
            review_payload->'source_assessments'
        ) > 0
    ),

    CHECK (
        decision <> 'revision_required'
        OR jsonb_array_length(
            review_payload->'required_changes'
        ) > 0
    ),

    CHECK (
        decision <> 'approved'
        OR jsonb_array_length(
            review_payload->'required_changes'
        ) = 0
    )
);

CREATE INDEX IF NOT EXISTS
    idx_script_fact_check_reviews_revision
ON public.script_fact_check_reviews(
    script_revision_id,
    reviewed_at DESC
);

CREATE TABLE IF NOT EXISTS
    public.script_fact_check_review_reports (

    review_id UUID NOT NULL
        REFERENCES public.script_fact_check_reviews(id)
        ON DELETE RESTRICT,

    fact_check_report_id UUID NOT NULL
        REFERENCES public.fact_check_agent_reports(id)
        ON DELETE RESTRICT,

    report_payload_snapshot JSONB NOT NULL
        CHECK (
            jsonb_typeof(report_payload_snapshot) = 'object'
        ),

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    PRIMARY KEY (
        review_id,
        fact_check_report_id
    )
);

CREATE INDEX IF NOT EXISTS
    idx_script_fact_check_review_reports_report
ON public.script_fact_check_review_reports(
    fact_check_report_id
);

CREATE OR REPLACE FUNCTION
    public.validate_script_fact_check_review()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
DECLARE
    target_review_id UUID;

    r public.script_fact_check_reviews%ROWTYPE;

    actual_report_count INTEGER;
    valid_report_count INTEGER;

BEGIN
    IF TG_TABLE_NAME = 'script_fact_check_reviews' THEN
        target_review_id := NEW.id;
    ELSE
        target_review_id := NEW.review_id;
    END IF;

    SELECT *
    INTO r
    FROM public.script_fact_check_reviews
    WHERE id = target_review_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Human review record not found';
    END IF;

    -- Verify selected script, version and exact snapshot.

    IF NOT EXISTS (
        SELECT 1

        FROM public.scriptwriter_agent_scripts s

        JOIN public.scriptwriter_agent_runs sw
            ON sw.id = s.scriptwriter_run_id

        LEFT JOIN public.script_revisions v
            ON v.id = r.script_revision_id
            AND v.scriptwriter_script_id = s.id

        LEFT JOIN public.script_revision_runs rr
            ON rr.id = v.revision_run_id

        WHERE s.id = r.scriptwriter_script_id
            AND sw.status = 'completed'

            AND (
                (
                    r.script_version_number = 1
                    AND r.script_revision_id IS NULL
                    AND s.review_status = 'pending_review'
                    AND r.script_payload_snapshot
                        = s.script_payload
                )
                OR
                (
                    r.script_version_number >= 2
                    AND v.id = r.script_revision_id
                    AND v.version_number = r.script_version_number
                    AND rr.status = 'completed'
                    AND v.review_status = 'pending_review'
                    AND v.publication_authorized = FALSE
                    AND r.script_payload_snapshot
                        = v.script_payload
                )
            )
    ) THEN

        RAISE EXCEPTION
            'Human review script version or snapshot mismatch';

    END IF;

    -- Do not create a new review for a superseded draft.

    IF EXISTS (
        SELECT 1
        FROM public.script_revisions v
        WHERE v.scriptwriter_script_id = r.scriptwriter_script_id
            AND v.version_number > r.script_version_number
    ) THEN

        RAISE EXCEPTION
            'Cannot review a superseded script version';

    END IF;

    -- Reconcile linked reports with the reviewed script.

    SELECT
        COUNT(*),

        COUNT(*) FILTER (
            WHERE fc.status = 'completed'

                AND fc.scriptwriter_script_id
                    = r.scriptwriter_script_id

                AND fc.script_revision_id
                    IS NOT DISTINCT FROM r.script_revision_id

                AND fc.script_payload_snapshot
                    = r.script_payload_snapshot

                AND l.report_payload_snapshot
                    = p.report_payload

                AND p.report_payload->>'scriptwriter_script_id'
                    = r.scriptwriter_script_id::TEXT

                AND p.report_payload->'script_revision_id'
                    = COALESCE(
                        to_jsonb(r.script_revision_id),
                        'null'::JSONB
                    )

                AND p.report_payload->>'script_version_number'
                    = r.script_version_number::TEXT

                AND p.assessment_scope
                    = 'supplied_evidence_only'

                AND p.publication_authorized = FALSE
        )

    INTO
        actual_report_count,
        valid_report_count

    FROM public.script_fact_check_review_reports l

    JOIN public.fact_check_agent_reports p
        ON p.id = l.fact_check_report_id

    JOIN public.fact_check_agent_runs fc
        ON fc.id = p.fact_check_run_id

    WHERE l.review_id = r.id;

    IF actual_report_count <> r.reviewed_report_count
        OR valid_report_count <> r.reviewed_report_count
    THEN

        RAISE EXCEPTION
            'Human review report count or snapshot mismatch';

    END IF;

    RETURN NEW;

END;
$$;

DROP TRIGGER IF EXISTS
    trg_validate_script_fact_check_review
ON public.script_fact_check_reviews;

CREATE CONSTRAINT TRIGGER
    trg_validate_script_fact_check_review

AFTER INSERT
ON public.script_fact_check_reviews

DEFERRABLE INITIALLY DEFERRED

FOR EACH ROW

EXECUTE FUNCTION
    public.validate_script_fact_check_review();

DROP TRIGGER IF EXISTS
    trg_validate_script_fact_check_review_report
ON public.script_fact_check_review_reports;

CREATE CONSTRAINT TRIGGER
    trg_validate_script_fact_check_review_report

AFTER INSERT
ON public.script_fact_check_review_reports

DEFERRABLE INITIALLY DEFERRED

FOR EACH ROW

EXECUTE FUNCTION
    public.validate_script_fact_check_review();

REVOKE ALL
ON public.script_fact_check_reviews
FROM PUBLIC;

REVOKE ALL
ON public.script_fact_check_review_reports
FROM PUBLIC;

COMMIT;
