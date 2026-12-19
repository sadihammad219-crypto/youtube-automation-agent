BEGIN;

CREATE TABLE public.script_approval_decisions (

    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    scriptwriter_script_id UUID NOT NULL
        REFERENCES public.scriptwriter_agent_scripts(id)
        ON DELETE RESTRICT,

    script_revision_id UUID,

    script_version_number INTEGER NOT NULL
        CHECK (script_version_number >= 1),

    fact_check_review_id UUID NOT NULL UNIQUE,

    fact_check_review_decision TEXT NOT NULL
        DEFAULT 'approved'
        CHECK (fact_check_review_decision = 'approved'),

    script_payload_snapshot JSONB NOT NULL
        CHECK (jsonb_typeof(script_payload_snapshot) = 'object'),

    fact_check_review_payload_snapshot JSONB NOT NULL
        CHECK (
            jsonb_typeof(fact_check_review_payload_snapshot)
                = 'object'
        ),

    reviewed_report_ids JSONB NOT NULL
        CHECK (
            CASE
                WHEN jsonb_typeof(reviewed_report_ids) = 'array'
                THEN jsonb_array_length(reviewed_report_ids) > 0
                ELSE FALSE
            END
        ),

    reviewer_identifier TEXT NOT NULL
        CHECK (length(btrim(reviewer_identifier)) > 0),

    decision TEXT NOT NULL
        CHECK (
            decision IN (
                'approved',
                'revision_required',
                'rejected'
            )
        ),

    review_notes TEXT NOT NULL
        CHECK (length(btrim(review_notes)) > 0),

    approval_version TEXT NOT NULL
        DEFAULT 'script_approval_v1'
        CHECK (approval_version = 'script_approval_v1'),

    approval_scope TEXT NOT NULL
        DEFAULT 'creative_planning_only'
        CHECK (approval_scope = 'creative_planning_only'),

    editorial_checklist JSONB NOT NULL
        CHECK (jsonb_typeof(editorial_checklist) = 'object'),

    required_changes JSONB NOT NULL DEFAULT '[]'::JSONB
        CHECK (jsonb_typeof(required_changes) = 'array'),

    publication_authorized BOOLEAN NOT NULL DEFAULT FALSE
        CHECK (publication_authorized = FALSE),

    reviewed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT fk_script_approval_revision
        FOREIGN KEY (
            script_revision_id,
            scriptwriter_script_id
        )
        REFERENCES public.script_revisions(
            id,
            scriptwriter_script_id
        )
        ON DELETE RESTRICT,

    CONSTRAINT fk_script_approval_fact_check
        FOREIGN KEY (
            fact_check_review_id,
            fact_check_review_decision
        )
        REFERENCES public.script_fact_check_reviews(
            id,
            decision
        )
        ON DELETE RESTRICT,

    CONSTRAINT uq_script_approval_version
        UNIQUE (
            scriptwriter_script_id,
            script_version_number
        ),

    CHECK (
        (
            script_version_number = 1
            AND script_revision_id IS NULL
        )
        OR
        (
            script_version_number >= 2
            AND script_revision_id IS NOT NULL
        )
    ),

    CHECK (
        decision <> 'revision_required'
        OR jsonb_array_length(required_changes) > 0
    ),

    CHECK (
        decision <> 'approved'
        OR (
            jsonb_array_length(required_changes) = 0

            AND editorial_checklist @> '{
                "narration_reviewed": true,
                "on_screen_text_reviewed": true,
                "audience_alignment_reviewed": true,
                "source_limitations_reviewed": true,
                "examples_reviewed": true,
                "estimated_pacing_reviewed": true
            }'::JSONB
        )
    )
);

CREATE INDEX idx_script_approval_revision
ON public.script_approval_decisions(
    script_revision_id,
    reviewed_at DESC
);

-- Eligible scripts require an exact human fact-check approval.

CREATE VIEW public.script_approval_candidates
WITH (security_invoker = true)
AS

SELECT
    h.id AS fact_check_review_id,

    h.scriptwriter_script_id,

    h.script_revision_id,

    h.script_version_number,

    cp.id AS channel_profile_id,

    h.script_payload_snapshot,

    h.review_payload
        AS fact_check_review_payload_snapshot,

    h.reviewed_report_count,

    linked.reviewed_report_ids,

    selected.content_format,

    selected.estimated_duration_seconds,

    selected.segment_count,

    selected.claim_count,

    selected.script_payload->>'script_title'
        AS script_title,

    h.reviewed_at AS fact_check_reviewed_at

FROM public.script_fact_check_reviews h

JOIN public.scriptwriter_agent_scripts s
    ON s.id = h.scriptwriter_script_id

JOIN public.scriptwriter_agent_runs sw
    ON sw.id = s.scriptwriter_run_id

JOIN public.research_agent_report_reviews rv
    ON rv.id = sw.research_review_id

JOIN public.research_agent_reports rp
    ON rp.id = rv.research_agent_report_id

LEFT JOIN public.script_revisions v
    ON v.id = h.script_revision_id
   AND v.scriptwriter_script_id = s.id

LEFT JOIN public.script_revision_runs rr
    ON rr.id = v.revision_run_id
   AND rr.scriptwriter_script_id = s.id

CROSS JOIN LATERAL (
    SELECT
        CASE
            WHEN h.script_revision_id IS NULL
            THEN s.script_payload
            ELSE v.script_payload
        END AS script_payload,

        CASE
            WHEN h.script_revision_id IS NULL
            THEN s.review_status
            ELSE v.review_status
        END AS review_status,

        CASE
            WHEN h.script_revision_id IS NULL
            THEN s.content_format
            ELSE v.content_format
        END AS content_format,

        CASE
            WHEN h.script_revision_id IS NULL
            THEN s.estimated_duration_seconds
            ELSE v.estimated_duration_seconds
        END AS estimated_duration_seconds,

        CASE
            WHEN h.script_revision_id IS NULL
            THEN s.segment_count
            ELSE v.segment_count
        END AS segment_count,

        CASE
            WHEN h.script_revision_id IS NULL
            THEN s.claim_count
            ELSE v.claim_count
        END AS claim_count
) selected

JOIN public.channel_profiles cp
    ON cp.id::TEXT =
       selected.script_payload->>'channel_profile_id'

CROSS JOIN LATERAL (
    SELECT
        COUNT(*)::INTEGER AS report_count,

        COUNT(*) FILTER (
            WHERE fc.status = 'completed'

              AND fc.scriptwriter_script_id =
                  h.scriptwriter_script_id

              AND fc.script_revision_id
                  IS NOT DISTINCT FROM h.script_revision_id

              AND fc.script_payload_snapshot =
                  h.script_payload_snapshot

              AND l.report_payload_snapshot =
                  fr.report_payload

              AND fr.report_payload->>'scriptwriter_script_id' =
                  h.scriptwriter_script_id::TEXT

              AND fr.report_payload->'script_revision_id' =
                  COALESCE(
                      to_jsonb(h.script_revision_id),
                      'null'::JSONB
                  )

              AND fr.report_payload->>'script_version_number' =
                  h.script_version_number::TEXT

              AND fr.assessment_scope =
                  'supplied_evidence_only'

              AND fr.review_status =
                  'pending_review'

              AND fr.publication_authorized = FALSE

        )::INTEGER AS valid_report_count,

        COALESCE(
            jsonb_agg(
                l.fact_check_report_id
                ORDER BY l.fact_check_report_id
            ),
            '[]'::JSONB
        ) AS reviewed_report_ids

    FROM public.script_fact_check_review_reports l

    JOIN public.fact_check_agent_reports fr
        ON fr.id = l.fact_check_report_id

    JOIN public.fact_check_agent_runs fc
        ON fc.id = fr.fact_check_run_id

    WHERE l.review_id = h.id
) linked

WHERE h.decision = 'approved'

  AND h.review_version = 'human_fact_check_v1'

  AND h.review_payload @> '{
      "decision": "approved",
      "review_scope": "supplied_evidence_only",
      "fact_check_approved": true,
      "independent_source_verification": false,
      "publication_authorized": false,
      "required_changes": []
  }'::JSONB

  AND h.review_payload->>'script_version_number' =
      h.script_version_number::TEXT

  AND h.review_payload->'required_changes' =
      '[]'::JSONB

  AND cp.status IN ('draft', 'active')

  AND sw.status = 'completed'

  AND sw.research_review_decision = 'approved'

  AND rv.decision = 'approved'

  AND rp.review_status = 'reviewed'

  AND rv.report_version = rp.report_version

  AND rv.report_payload_snapshot = rp.report_payload

  AND selected.script_payload->>'research_review_id' =
      rv.id::TEXT

  AND selected.script_payload->>'research_agent_report_id' =
      rp.id::TEXT

  AND selected.review_status = 'pending_review'

  AND selected.script_payload =
      h.script_payload_snapshot

  AND selected.script_payload @> '{
      "script_status": "unverified_draft",
      "review_status": "pending_review",
      "research_review_decision": "approved",
      "fact_check_required": true,
      "human_review_required": true,
      "publication_authorized": false
  }'::JSONB

  AND selected.script_payload->'source_evidence' =
      s.script_payload->'source_evidence'

  AND selected.script_payload->'topic' =
      s.script_payload->'topic'

  AND selected.script_payload->'audience' =
      s.script_payload->'audience'

  AND (
      (
          h.script_version_number = 1

          AND h.script_revision_id IS NULL

          AND selected.script_payload->>'agent_code' =
              'AGT-03'
      )

      OR

      (
          h.script_version_number >= 2

          AND v.id = h.script_revision_id

          AND v.version_number =
              h.script_version_number

          AND rr.status = 'completed'

          AND v.publication_authorized = FALSE

          AND selected.script_payload->>'agent_code' =
              'SCR-04'

          AND selected.script_payload->>'original_script_id' =
              s.id::TEXT

          AND selected.script_payload->>'version_number' =
              h.script_version_number::TEXT
      )
  )

  AND linked.report_count = h.reviewed_report_count

  AND linked.valid_report_count = h.reviewed_report_count

  -- Reject superseded versions.

  AND NOT EXISTS (
      SELECT 1

      FROM public.script_revisions newer

      WHERE newer.scriptwriter_script_id =
            h.scriptwriter_script_id

        AND newer.version_number >
            h.script_version_number
  )

  -- Reject unfinished reassessments or completed assessments
  -- not included in the human review.

  AND NOT EXISTS (
      SELECT 1

      FROM public.fact_check_agent_runs fc

      WHERE fc.scriptwriter_script_id =
            h.scriptwriter_script_id

        AND fc.script_revision_id
            IS NOT DISTINCT FROM h.script_revision_id

        AND (
            fc.status = 'running'

            OR

            (
                fc.status = 'completed'

                AND NOT EXISTS (
                    SELECT 1

                    FROM public.fact_check_agent_reports fr

                    JOIN public.script_fact_check_review_reports l
                        ON l.fact_check_report_id = fr.id

                    WHERE fr.fact_check_run_id = fc.id

                      AND l.review_id = h.id
                )
            )
        )
  );

-- Ensure every new decision matches an eligible script snapshot.

CREATE FUNCTION public.validate_script_approval_decision()

RETURNS TRIGGER

LANGUAGE plpgsql

SET search_path = pg_catalog, public

AS $$
BEGIN

    IF NOT EXISTS (
        SELECT 1

        FROM public.script_approval_candidates c

        WHERE c.fact_check_review_id =
              NEW.fact_check_review_id

          AND c.scriptwriter_script_id =
              NEW.scriptwriter_script_id

          AND c.script_revision_id
              IS NOT DISTINCT FROM NEW.script_revision_id

          AND c.script_version_number =
              NEW.script_version_number

          AND c.script_payload_snapshot =
              NEW.script_payload_snapshot

          AND c.fact_check_review_payload_snapshot =
              NEW.fact_check_review_payload_snapshot

          AND c.reviewed_report_ids =
              NEW.reviewed_report_ids

    ) THEN

        RAISE EXCEPTION
            'Script approval requires an eligible fact-check approval and exact snapshots';

    END IF;

    RETURN NEW;

END;
$$;

CREATE TRIGGER trg_validate_script_approval_decision

BEFORE INSERT

ON public.script_approval_decisions

FOR EACH ROW

EXECUTE FUNCTION
    public.validate_script_approval_decision();

-- Read-only approval gate for future creative workflows.

CREATE VIEW public.script_creative_approval_gate
WITH (security_invoker = true)
AS

SELECT
    a.id AS script_approval_id,

    a.scriptwriter_script_id,

    a.script_revision_id,

    a.script_version_number,

    a.fact_check_review_id,

    c.channel_profile_id,

    a.approval_version,

    a.approval_scope,

    a.decision AS script_approval_decision,

    c.script_title,

    c.content_format,

    c.estimated_duration_seconds,

    c.segment_count,

    c.claim_count,

    a.script_payload_snapshot,

    a.reviewed_report_ids,

    a.editorial_checklist,

    a.reviewed_at AS script_approved_at,

    TRUE AS fact_check_approved,

    TRUE AS script_approved,

    TRUE AS creative_planning_authorized,

    FALSE AS automatic_dispatch_authorized,

    FALSE AS publication_authorized

FROM public.script_approval_decisions a

JOIN public.script_approval_candidates c
    ON c.fact_check_review_id = a.fact_check_review_id

   AND c.scriptwriter_script_id = a.scriptwriter_script_id

   AND c.script_revision_id
       IS NOT DISTINCT FROM a.script_revision_id

   AND c.script_version_number = a.script_version_number

   AND c.script_payload_snapshot = a.script_payload_snapshot

   AND c.fact_check_review_payload_snapshot =
       a.fact_check_review_payload_snapshot

   AND c.reviewed_report_ids = a.reviewed_report_ids

WHERE a.decision = 'approved'

  AND a.approval_scope = 'creative_planning_only'

  AND a.publication_authorized = FALSE;

REVOKE ALL
ON public.script_approval_decisions,
   public.script_approval_candidates,
   public.script_creative_approval_gate
FROM PUBLIC;

REVOKE EXECUTE
ON FUNCTION public.validate_script_approval_decision()
FROM PUBLIC;

COMMIT;
