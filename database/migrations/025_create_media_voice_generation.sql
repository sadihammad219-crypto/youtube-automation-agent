BEGIN;

CREATE VIEW public.media_voice_eligible_context
WITH (security_invoker = true)
AS

WITH eligible AS (
    SELECT
        s.id AS storyboard_id,
        r.id AS storyboard_run_id,

        e.channel_profile_id,
        e.script_approval_id,
        e.creative_agent_plan_id,
        e.scriptwriter_script_id,
        e.script_revision_id,
        e.script_version_number,
        e.fact_check_review_id,
        e.supervisor_plan_id,
        e.script_title,
        e.estimated_duration_seconds,

        s.scene_count,

        e.script_payload_snapshot,
        s.storyboard_payload,
        r.context_snapshot
            AS storyboard_context_snapshot

    FROM public.media_storyboards s

    JOIN public.media_storyboard_runs r
        ON r.id = s.storyboard_run_id

    JOIN public.media_storyboard_eligible_context e
        ON e.script_approval_id = r.script_approval_id

        AND e.creative_agent_plan_id =
            r.creative_agent_plan_id

        AND e.context_snapshot =
            r.context_snapshot

    WHERE r.status = 'completed'
        AND r.completed_at IS NOT NULL

        AND s.creative_agent_plan_id =
            r.creative_agent_plan_id

        AND s.storyboard_version =
            r.storyboard_version

        AND s.storyboard_payload =
            e.storyboard_payload

        AND s.scene_count = e.scene_count

        AND s.scene_count BETWEEN 1 AND 10

        AND s.review_status = 'pending_review'
        AND s.storyboard_approved = FALSE
        AND s.media_generation_authorized = FALSE
        AND s.rendering_authorized = FALSE
        AND s.automatic_dispatch_authorized = FALSE
        AND s.publication_authorized = FALSE

        AND s.storyboard_payload->>'content_format'
            = 'shorts'
),

manifest AS (
    SELECT
        e.*,

        p.segment_count,
        p.narration_segments

    FROM eligible e

    CROSS JOIN LATERAL (
        SELECT
            COUNT(*)::INTEGER AS segment_count,

            SUM(
                (sg.segment->>'duration_seconds')::INTEGER
            ) AS total_duration_seconds,

            BOOL_AND(
                COALESCE(
                    sc.scene->>'scene_id' =
                        'SCN-' || lpad(sc.pos::TEXT, 2, '0')

                    AND sg.segment->>'segment_id' =
                        'SEG-' || lpad(sg.pos::TEXT, 2, '0')

                    AND sc.scene->>'segment_id' =
                        sg.segment->>'segment_id'

                    AND sc.scene->>'narration' =
                        sg.segment->>'narration'

                    AND jsonb_typeof(
                        sg.segment->'narration'
                    ) = 'string'

                    AND length(
                        btrim(sg.segment->>'narration')
                    ) > 0

                    AND length(
                        sg.segment->>'narration'
                    ) <= 1000

                    AND (
                        sg.segment->>'duration_seconds'
                    )::INTEGER BETWEEN 1 AND 60,

                    FALSE
                )
            ) AS narration_valid,

            jsonb_agg(
                jsonb_build_object(
                    'sequence', sg.pos,

                    'scene_id',
                        sc.scene->>'scene_id',

                    'segment_id',
                        sg.segment->>'segment_id',

                    'narration_text',
                        sg.segment->>'narration',

                    'narration_sha256',
                        encode(
                            sha256(
                                convert_to(
                                    sg.segment->>'narration',
                                    'UTF8'
                                )
                            ),
                            'hex'
                        ),

                    'estimated_duration_ms',
                        (
                            sg.segment->>'duration_seconds'
                        )::INTEGER * 1000
                )

                ORDER BY sg.pos

            ) AS narration_segments

        FROM jsonb_array_elements(
            e.script_payload_snapshot->'segments'
        ) WITH ORDINALITY AS sg(segment, pos)

        JOIN LATERAL jsonb_array_elements(
            e.storyboard_payload->'scenes'
        ) WITH ORDINALITY AS sc(scene, pos)

            ON sc.pos = sg.pos

    ) p

    WHERE p.segment_count = e.scene_count

        AND p.segment_count =
            jsonb_array_length(
                e.script_payload_snapshot->'segments'
            )

        AND p.segment_count =
            jsonb_array_length(
                e.storyboard_payload->'scenes'
            )

        AND p.total_duration_seconds =
            e.estimated_duration_seconds

        AND p.narration_valid IS TRUE
)

SELECT
    m.*,

    jsonb_build_object(

        'storyboard_id', m.storyboard_id,

        'storyboard_run_id', m.storyboard_run_id,

        'channel_profile_id', m.channel_profile_id,

        'script_approval_id', m.script_approval_id,

        'creative_agent_plan_id',
            m.creative_agent_plan_id,

        'scriptwriter_script_id',
            m.scriptwriter_script_id,

        'script_revision_id',
            m.script_revision_id,

        'script_version_number',
            m.script_version_number,

        'fact_check_review_id',
            m.fact_check_review_id,

        'supervisor_plan_id',
            m.supervisor_plan_id,

        'script_title', m.script_title,

        'estimated_duration_seconds',
            m.estimated_duration_seconds,

        'scene_count', m.scene_count,

        'segment_count', m.segment_count,

        'script_payload_snapshot',
            m.script_payload_snapshot,

        'storyboard_payload',
            m.storyboard_payload,

        'storyboard_context_snapshot',
            m.storyboard_context_snapshot,

        'narration_segments',
            m.narration_segments

    ) AS context_snapshot

FROM manifest m;


CREATE TABLE public.media_voice_generation_authorizations (

    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    storyboard_id UUID NOT NULL
        REFERENCES public.media_storyboards(id)
        ON DELETE RESTRICT,

    context_snapshot JSONB NOT NULL
        CHECK (jsonb_typeof(context_snapshot) = 'object'),

    reviewer_identifier TEXT NOT NULL
        CHECK (length(btrim(reviewer_identifier)) > 0),

    approval_reason TEXT NOT NULL
        CHECK (length(btrim(approval_reason)) > 0),

    approved_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    provider TEXT NOT NULL DEFAULT 'local_kokoro'
        CHECK (provider = 'local_kokoro'),

    model_id TEXT NOT NULL
        DEFAULT 'kokoro-82m-v1.0-onnx-int8'
        CHECK (
            model_id = 'kokoro-82m-v1.0-onnx-int8'
        ),

    model_sha256 TEXT NOT NULL
        DEFAULT 'ae315a79b623f244700e4afb9246c46a26066782e049ba174bf3ba433970ee9c'

        CHECK (
            model_sha256 =
            'ae315a79b623f244700e4afb9246c46a26066782e049ba174bf3ba433970ee9c'
        ),

    voices_sha256 TEXT NOT NULL
        DEFAULT 'bca610b8308e8d99f32e6fe4197e7ec01679264efed0cac9140fe9c29f1fbf7d'

        CHECK (
            voices_sha256 =
            'bca610b8308e8d99f32e6fe4197e7ec01679264efed0cac9140fe9c29f1fbf7d'
        ),

    voice_id TEXT NOT NULL DEFAULT 'af_heart'
        CHECK (voice_id = 'af_heart'),

    language_code TEXT NOT NULL DEFAULT 'en-us'
        CHECK (language_code = 'en-us'),

    speed NUMERIC(3, 2) NOT NULL DEFAULT 1.00
        CHECK (speed = 1.00),

    audio_mime_type TEXT NOT NULL DEFAULT 'audio/wav'
        CHECK (audio_mime_type = 'audio/wav'),

    sample_rate_hz INTEGER NOT NULL DEFAULT 24000
        CHECK (sample_rate_hz = 24000),

    channel_count INTEGER NOT NULL DEFAULT 1
        CHECK (channel_count = 1),

    bits_per_sample INTEGER NOT NULL DEFAULT 16
        CHECK (bits_per_sample = 16),

    max_audio_seconds INTEGER NOT NULL DEFAULT 60
        CHECK (max_audio_seconds = 60),

    approved_segment_count INTEGER NOT NULL
        CHECK (approved_segment_count BETWEEN 1 AND 10),

    max_generation_requests INTEGER NOT NULL
        CHECK (
            max_generation_requests =
                approved_segment_count
        ),

    requests_per_segment INTEGER NOT NULL DEFAULT 1
        CHECK (requests_per_segment = 1),

    generation_version TEXT NOT NULL
        DEFAULT 'voice_generation_v1'
        CHECK (
            generation_version = 'voice_generation_v1'
        ),

    approval_scope TEXT NOT NULL
        DEFAULT 'narration_audio_draft_generation_only'
        CHECK (
            approval_scope =
                'narration_audio_draft_generation_only'
        ),

    provider_selection_approved BOOLEAN NOT NULL
        DEFAULT TRUE
        CHECK (provider_selection_approved = TRUE),

    voice_generation_authorized BOOLEAN NOT NULL
        DEFAULT TRUE
        CHECK (voice_generation_authorized = TRUE),

    paid_usage_authorized BOOLEAN NOT NULL DEFAULT FALSE
        CHECK (paid_usage_authorized = FALSE),

    automatic_retries_authorized BOOLEAN NOT NULL DEFAULT FALSE
        CHECK (automatic_retries_authorized = FALSE),

    voice_cloning_authorized BOOLEAN NOT NULL DEFAULT FALSE
        CHECK (voice_cloning_authorized = FALSE),

    rendering_authorized BOOLEAN NOT NULL DEFAULT FALSE
        CHECK (rendering_authorized = FALSE),

    automatic_dispatch_authorized BOOLEAN NOT NULL DEFAULT FALSE
        CHECK (automatic_dispatch_authorized = FALSE),

    publication_authorized BOOLEAN NOT NULL DEFAULT FALSE
        CHECK (publication_authorized = FALSE),

    UNIQUE (id, storyboard_id)
);


CREATE INDEX idx_media_voice_auth_storyboard
ON public.media_voice_generation_authorizations (
    storyboard_id,
    approved_at DESC
);


CREATE FUNCTION public.validate_media_voice_authorization()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public, pg_temp
AS $$
DECLARE
    eligible public.media_voice_eligible_context%ROWTYPE;
BEGIN

    IF TG_OP <> 'INSERT' THEN
        RAISE EXCEPTION
            'Voice generation authorization is immutable';
    END IF;

    SELECT *
    INTO eligible
    FROM public.media_voice_eligible_context
    WHERE storyboard_id = NEW.storyboard_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Storyboard is not eligible for narration';
    END IF;

    IF NEW.context_snapshot IS DISTINCT FROM
        eligible.context_snapshot
    THEN
        RAISE EXCEPTION
            'Narration authorization context mismatch';
    END IF;

    IF NEW.approved_segment_count IS DISTINCT FROM
        eligible.segment_count
    THEN
        RAISE EXCEPTION
            'Authorized narration segment count mismatch';
    END IF;

    RETURN NEW;

END;
$$;


CREATE TRIGGER trg_validate_media_voice_authorization
BEFORE INSERT OR UPDATE OR DELETE
ON public.media_voice_generation_authorizations
FOR EACH ROW
EXECUTE FUNCTION public.validate_media_voice_authorization();


REVOKE ALL
ON public.media_voice_eligible_context,
   public.media_voice_generation_authorizations
FROM PUBLIC;

REVOKE EXECUTE
ON FUNCTION public.validate_media_voice_authorization()
FROM PUBLIC;



CREATE VIEW public.media_voice_generation_eligible_context
WITH (security_invoker = true)
AS

SELECT
    a.id AS generation_authorization_id,

    a.storyboard_id,
    e.storyboard_run_id,
    e.channel_profile_id,
    e.script_approval_id,
    e.creative_agent_plan_id,
    e.scriptwriter_script_id,
    e.script_revision_id,
    e.script_version_number,
    e.fact_check_review_id,
    e.supervisor_plan_id,

    e.script_title,
    e.estimated_duration_seconds,
    e.scene_count,
    e.narration_segments,

    a.context_snapshot,

    (
        (to_jsonb(a) - 'approved_at')
        ||
        jsonb_build_object(
            'approved_at',
            to_char(
                a.approved_at AT TIME ZONE 'UTC',
                'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'
            )
        )
    ) AS authorization_snapshot,

    a.approved_segment_count,
    a.max_generation_requests,
    a.requests_per_segment,
    a.generation_version,
    a.approval_scope,

    a.provider,
    a.model_id,
    a.model_sha256,
    a.voices_sha256,
    a.voice_id,
    a.language_code,
    a.speed,

    a.audio_mime_type,
    a.sample_rate_hz,
    a.channel_count,
    a.bits_per_sample,
    a.max_audio_seconds,

    a.provider_selection_approved,
    a.voice_generation_authorized,
    a.paid_usage_authorized,
    a.automatic_retries_authorized,
    a.voice_cloning_authorized,
    a.rendering_authorized,
    a.automatic_dispatch_authorized,
    a.publication_authorized

FROM public.media_voice_generation_authorizations a

JOIN public.media_voice_eligible_context e
    ON e.storyboard_id = a.storyboard_id

    AND e.context_snapshot =
        a.context_snapshot

    AND e.segment_count =
        a.approved_segment_count

WHERE a.provider_selection_approved = TRUE

    AND a.voice_generation_authorized = TRUE

    AND a.max_generation_requests =
        e.segment_count

    AND a.paid_usage_authorized = FALSE
    AND a.automatic_retries_authorized = FALSE
    AND a.voice_cloning_authorized = FALSE
    AND a.rendering_authorized = FALSE
    AND a.automatic_dispatch_authorized = FALSE
    AND a.publication_authorized = FALSE;


CREATE VIEW public.media_voice_request_candidates
WITH (security_invoker = true)
AS

SELECT
    e.generation_authorization_id,

    e.storyboard_id,
    e.channel_profile_id,
    e.script_version_number,

    (s.segment->>'sequence')::INTEGER
        AS sequence_number,

    s.segment->>'scene_id'
        AS scene_id,

    s.segment->>'segment_id'
        AS segment_id,

    s.segment->>'narration_text'
        AS narration_text,

    s.segment->>'narration_sha256'
        AS narration_sha256,

    (s.segment->>'estimated_duration_ms')::INTEGER
        AS estimated_duration_ms,

    s.segment || jsonb_build_object(

        'provider', e.provider,

        'model_id', e.model_id,

        'model_sha256', e.model_sha256,

        'voices_sha256', e.voices_sha256,

        'voice_id', e.voice_id,

        'language_code', e.language_code,

        'speed', e.speed,

        'audio_mime_type', e.audio_mime_type,

        'audio_encoding', 'pcm_s16le',

        'sample_rate_hz', e.sample_rate_hz,

        'channel_count', e.channel_count,

        'bits_per_sample', e.bits_per_sample,

        'max_audio_seconds', e.max_audio_seconds,

        'voice_generation_authorized', TRUE,

        'paid_usage_authorized', FALSE,

        'automatic_retries_authorized', FALSE,

        'voice_cloning_authorized', FALSE,

        'rendering_authorized', FALSE,

        'automatic_dispatch_authorized', FALSE,

        'publication_authorized', FALSE

    ) AS request_payload

FROM public.media_voice_generation_eligible_context e

CROSS JOIN LATERAL jsonb_array_elements(
    e.narration_segments
) AS s(segment);


CREATE TABLE public.media_voice_generation_runs (

    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    generation_authorization_id UUID NOT NULL,

    storyboard_id UUID NOT NULL,

    authorization_snapshot JSONB NOT NULL
        CHECK (
            jsonb_typeof(authorization_snapshot)
                = 'object'
        ),

    n8n_execution_id TEXT NOT NULL UNIQUE
        CHECK (
            length(btrim(n8n_execution_id)) > 0
        ),

    generation_version TEXT NOT NULL
        DEFAULT 'voice_generation_v1'
        CHECK (
            generation_version =
                'voice_generation_v1'
        ),

    execution_mode TEXT NOT NULL
        DEFAULT 'live_draft'
        CHECK (
            execution_mode IN (
                'live_draft',
                'controlled_failure_test'
            )
        ),

    expected_request_count INTEGER NOT NULL
        CHECK (
            expected_request_count BETWEEN 1 AND 10
        ),

    status TEXT NOT NULL DEFAULT 'running'
        CHECK (
            status IN (
                'running',
                'completed',
                'failed'
            )
        ),

    failed_stage TEXT,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    completed_at TIMESTAMPTZ,

    failed_at TIMESTAMPTZ,

    CONSTRAINT fk_voice_run_authorization

        FOREIGN KEY (
            generation_authorization_id,
            storyboard_id
        )

        REFERENCES public.media_voice_generation_authorizations (
            id,
            storyboard_id
        )

        ON DELETE RESTRICT,

    UNIQUE (
        id,
        generation_authorization_id
    ),

    CHECK (
        (
            status = 'running'

            AND completed_at IS NULL
            AND failed_at IS NULL
            AND failed_stage IS NULL
        )

        OR

        (
            status = 'completed'

            AND execution_mode = 'live_draft'

            AND completed_at IS NOT NULL
            AND completed_at >= created_at
            AND failed_at IS NULL
            AND failed_stage IS NULL
        )

        OR

        (
            status = 'failed'

            AND completed_at IS NULL
            AND failed_at IS NOT NULL
            AND failed_at >= created_at

            AND failed_stage IS NOT NULL
            AND length(btrim(failed_stage)) > 0
        )
    )
);


CREATE UNIQUE INDEX uq_media_voice_live_run

ON public.media_voice_generation_runs (
    generation_authorization_id
)

WHERE execution_mode = 'live_draft';


CREATE INDEX idx_media_voice_runs_storyboard

ON public.media_voice_generation_runs (
    storyboard_id,
    created_at DESC
);


CREATE TABLE public.media_voice_generation_requests (

    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    voice_generation_run_id UUID NOT NULL,

    generation_authorization_id UUID NOT NULL,

    sequence_number INTEGER NOT NULL
        CHECK (
            sequence_number BETWEEN 1 AND 10
        ),

    scene_id TEXT NOT NULL
        CHECK (
            scene_id =
                'SCN-' ||
                lpad(sequence_number::TEXT, 2, '0')
        ),

    segment_id TEXT NOT NULL
        CHECK (
            segment_id =
                'SEG-' ||
                lpad(sequence_number::TEXT, 2, '0')
        ),

    narration_text TEXT NOT NULL
        CHECK (
            length(btrim(narration_text)) > 0

            AND length(narration_text) <= 1000
        ),

    narration_sha256 TEXT NOT NULL
        CHECK (
            narration_sha256 =
                encode(
                    sha256(
                        convert_to(
                            narration_text,
                            'UTF8'
                        )
                    ),
                    'hex'
                )
        ),

    estimated_duration_ms INTEGER NOT NULL
        CHECK (
            estimated_duration_ms
                BETWEEN 1000 AND 60000
        ),

    request_payload JSONB NOT NULL,

    worker_claimed_at TIMESTAMPTZ,

    status TEXT NOT NULL DEFAULT 'running'
        CHECK (
            status IN (
                'running',
                'completed',
                'failed'
            )
        ),

    failed_stage TEXT,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    completed_at TIMESTAMPTZ,

    failed_at TIMESTAMPTZ,

    CONSTRAINT fk_voice_request_run

        FOREIGN KEY (
            voice_generation_run_id,
            generation_authorization_id
        )

        REFERENCES public.media_voice_generation_runs (
            id,
            generation_authorization_id
        )

        ON DELETE RESTRICT,

    UNIQUE (
        generation_authorization_id,
        segment_id
    ),

    UNIQUE (
        voice_generation_run_id,
        sequence_number
    ),

    UNIQUE (
        id,
        voice_generation_run_id,
        generation_authorization_id,
        segment_id
    ),

    CHECK (
        jsonb_typeof(request_payload) = 'object'

        AND request_payload @> jsonb_build_object(

            'sequence', sequence_number,

            'scene_id', scene_id,

            'segment_id', segment_id,

            'narration_text', narration_text,

            'narration_sha256', narration_sha256,

            'estimated_duration_ms',
                estimated_duration_ms
        )
    ),

    CHECK (
        worker_claimed_at IS NULL

        OR worker_claimed_at >= created_at
    ),

    CHECK (
        (
            status = 'running'

            AND completed_at IS NULL
            AND failed_at IS NULL
            AND failed_stage IS NULL
        )

        OR

        (
            status = 'completed'

            AND worker_claimed_at IS NOT NULL

            AND completed_at IS NOT NULL

            AND completed_at >= worker_claimed_at

            AND failed_at IS NULL
            AND failed_stage IS NULL
        )

        OR

        (
            status = 'failed'

            AND completed_at IS NULL

            AND failed_at IS NOT NULL

            AND failed_at >= created_at

            AND (
                worker_claimed_at IS NULL

                OR failed_at >= worker_claimed_at
            )

            AND failed_stage IS NOT NULL

            AND length(btrim(failed_stage)) > 0
        )
    )
);


CREATE INDEX idx_media_voice_requests_run_status

ON public.media_voice_generation_requests (
    voice_generation_run_id,
    status
);


REVOKE ALL
ON public.media_voice_generation_eligible_context,
   public.media_voice_request_candidates,
   public.media_voice_generation_runs,
   public.media_voice_generation_requests
FROM PUBLIC;



CREATE FUNCTION public.media_voice_wav_metadata_matches(

    p_audio BYTEA,

    p_frame_count INTEGER

)
RETURNS BOOLEAN
LANGUAGE plpgsql
IMMUTABLE
STRICT
PARALLEL SAFE
SET search_path = pg_catalog, pg_temp
AS $$
DECLARE
    audio_size BIGINT;

    riff_size BIGINT;

    data_size BIGINT;

BEGIN

    IF p_frame_count NOT BETWEEN 6000 AND 1440000
    THEN
        RETURN FALSE;
    END IF;

    audio_size := octet_length(p_audio);

    IF audio_size <> 44 + p_frame_count::BIGINT * 2
    THEN
        RETURN FALSE;
    END IF;

    IF substring(p_audio FROM 1 FOR 4)
        <> decode('52494646', 'hex')
    THEN
        RETURN FALSE;
    END IF;

    IF substring(p_audio FROM 9 FOR 4)
        <> decode('57415645', 'hex')
    THEN
        RETURN FALSE;
    END IF;

    IF substring(p_audio FROM 13 FOR 28)

        <> decode(
            '666d74201000000001000100c05d000080bb00000200100064617461',
            'hex'
        )
    THEN
        RETURN FALSE;
    END IF;

    riff_size :=
          get_byte(p_audio, 4)::BIGINT

        + get_byte(p_audio, 5)::BIGINT * 256

        + get_byte(p_audio, 6)::BIGINT * 65536

        + get_byte(p_audio, 7)::BIGINT * 16777216;

    data_size :=
          get_byte(p_audio, 40)::BIGINT

        + get_byte(p_audio, 41)::BIGINT * 256

        + get_byte(p_audio, 42)::BIGINT * 65536

        + get_byte(p_audio, 43)::BIGINT * 16777216;

    RETURN
        riff_size = audio_size - 8

        AND data_size =
            p_frame_count::BIGINT * 2;

END;
$$;


REVOKE EXECUTE
ON FUNCTION public.media_voice_wav_metadata_matches(
    BYTEA,
    INTEGER
)
FROM PUBLIC;



CREATE TABLE public.media_generated_voice_audio (

    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    voice_generation_request_id UUID NOT NULL UNIQUE,

    voice_generation_run_id UUID NOT NULL,

    generation_authorization_id UUID NOT NULL,

    segment_id TEXT NOT NULL,

    n8n_execution_id TEXT NOT NULL
        CHECK (
            length(btrim(n8n_execution_id)) > 0
        ),

    narration_sha256 TEXT NOT NULL
        CHECK (
            narration_sha256 ~ '^[a-f0-9]{64}$'
        ),

    provider TEXT NOT NULL
        CHECK (provider = 'local_kokoro'),

    model_id TEXT NOT NULL
        CHECK (
            model_id = 'kokoro-82m-v1.0-onnx-int8'
        ),

    model_sha256 TEXT NOT NULL
        CHECK (
            model_sha256 =
            'ae315a79b623f244700e4afb9246c46a26066782e049ba174bf3ba433970ee9c'
        ),

    voices_sha256 TEXT NOT NULL
        CHECK (
            voices_sha256 =
            'bca610b8308e8d99f32e6fe4197e7ec01679264efed0cac9140fe9c29f1fbf7d'
        ),

    voice_id TEXT NOT NULL
        CHECK (voice_id = 'af_heart'),

    language_code TEXT NOT NULL
        CHECK (language_code = 'en-us'),

    speed NUMERIC(3, 2) NOT NULL
        CHECK (speed = 1.00),

    audio_bytes BYTEA NOT NULL,

    audio_sha256 TEXT NOT NULL
        CHECK (
            audio_sha256 =
                encode(
                    sha256(audio_bytes),
                    'hex'
                )
        ),

    audio_mime_type TEXT NOT NULL
        CHECK (audio_mime_type = 'audio/wav'),

    audio_encoding TEXT NOT NULL
        CHECK (audio_encoding = 'pcm_s16le'),

    sample_rate_hz INTEGER NOT NULL
        CHECK (sample_rate_hz = 24000),

    channel_count INTEGER NOT NULL
        CHECK (channel_count = 1),

    bits_per_sample INTEGER NOT NULL
        CHECK (bits_per_sample = 16),

    frame_count INTEGER NOT NULL
        CHECK (
            frame_count BETWEEN 6000 AND 1440000
        ),

    duration_ms INTEGER NOT NULL
        CHECK (
            duration_ms = (
                frame_count::BIGINT * 1000 + 12000
            ) / 24000
        ),

    byte_count INTEGER NOT NULL
        CHECK (
            byte_count =
                octet_length(audio_bytes)

            AND byte_count =
                44 + frame_count::BIGINT * 2

            AND byte_count
                BETWEEN 12044 AND 2880044
        ),

    inference_ms INTEGER NOT NULL
        CHECK (inference_ms >= 0),

    audio_peak NUMERIC(7, 6) NOT NULL
        CHECK (
            audio_peak BETWEEN 0.001 AND 1.000000
        ),

    worker_response_metadata JSONB NOT NULL,

    audio_validation_passed BOOLEAN NOT NULL
        DEFAULT TRUE
        CHECK (
            audio_validation_passed = TRUE
        ),

    full_pcm_read_verified BOOLEAN NOT NULL
        DEFAULT TRUE
        CHECK (
            full_pcm_read_verified = TRUE
        ),

    review_status TEXT NOT NULL
        DEFAULT 'pending_review'
        CHECK (
            review_status = 'pending_review'
        ),

    licensing_status TEXT NOT NULL
        DEFAULT 'pending_verification'
        CHECK (
            licensing_status =
                'pending_verification'
        ),

    human_audio_review_required BOOLEAN NOT NULL
        DEFAULT TRUE
        CHECK (
            human_audio_review_required = TRUE
        ),

    audio_review_completed BOOLEAN NOT NULL
        DEFAULT FALSE
        CHECK (
            audio_review_completed = FALSE
        ),

    asset_licensing_verified BOOLEAN NOT NULL
        DEFAULT FALSE
        CHECK (
            asset_licensing_verified = FALSE
        ),

    timeline_alignment_verified BOOLEAN NOT NULL
        DEFAULT FALSE
        CHECK (
            timeline_alignment_verified = FALSE
        ),

    rendering_authorized BOOLEAN NOT NULL
        DEFAULT FALSE
        CHECK (
            rendering_authorized = FALSE
        ),

    automatic_dispatch_authorized BOOLEAN NOT NULL
        DEFAULT FALSE
        CHECK (
            automatic_dispatch_authorized = FALSE
        ),

    publication_authorized BOOLEAN NOT NULL
        DEFAULT FALSE
        CHECK (
            publication_authorized = FALSE
        ),

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT fk_generated_voice_request

        FOREIGN KEY (

            voice_generation_request_id,

            voice_generation_run_id,

            generation_authorization_id,

            segment_id

        )

        REFERENCES public.media_voice_generation_requests (

            id,

            voice_generation_run_id,

            generation_authorization_id,

            segment_id

        )

        ON DELETE RESTRICT,

    UNIQUE (
        generation_authorization_id,
        segment_id
    ),

    CHECK (
        public.media_voice_wav_metadata_matches(
            audio_bytes,
            frame_count
        ) IS TRUE
    ),

    CHECK (
        jsonb_typeof(worker_response_metadata)
            = 'object'

        AND worker_response_metadata =
            jsonb_build_object(

                'voice_generation_request_id',
                    voice_generation_request_id,

                'voice_generation_run_id',
                    voice_generation_run_id,

                'generation_authorization_id',
                    generation_authorization_id,

                'n8n_execution_id',
                    n8n_execution_id,

                'provider', provider,

                'model_id', model_id,

                'model_sha256', model_sha256,

                'voices_sha256', voices_sha256,

                'voice_id', voice_id,

                'language_code', language_code,

                'speed', speed,

                'narration_sha256',
                    narration_sha256,

                'audio_sha256', audio_sha256,

                'audio_mime_type', audio_mime_type,

                'audio_encoding', audio_encoding,

                'sample_rate_hz', sample_rate_hz,

                'channel_count', channel_count,

                'bits_per_sample', bits_per_sample,

                'frame_count', frame_count,

                'duration_ms', duration_ms,

                'byte_count', byte_count,

                'inference_ms', inference_ms,

                'audio_peak', audio_peak,

                'audio_validation_passed', TRUE,

                'full_pcm_read_verified', TRUE,

                'human_audio_review_required', TRUE,

                'asset_licensing_verified', FALSE,

                'rendering_authorized', FALSE,

                'publication_authorized', FALSE
            )
    )
);


CREATE INDEX idx_generated_voice_run

ON public.media_generated_voice_audio (
    voice_generation_run_id,
    segment_id
);


REVOKE ALL
ON public.media_generated_voice_audio
FROM PUBLIC;



CREATE FUNCTION public.validate_media_voice_generation_run()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public, pg_temp
AS $$
DECLARE
    eligible public.media_voice_generation_eligible_context%ROWTYPE;

    request_count INTEGER;

    completed_request_count INTEGER;

    verified_audio_count INTEGER;

BEGIN

    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION
            'Voice generation run cannot be deleted';
    END IF;


    IF TG_OP = 'INSERT' THEN

        IF NEW.status <> 'running' THEN
            RAISE EXCEPTION
                'Voice generation run must start as running';
        END IF;

    ELSE

        IF OLD.status <> 'running'

            OR NEW.status NOT IN (
                'completed',
                'failed'
            )
        THEN
            RAISE EXCEPTION
                'Invalid voice generation run status transition';
        END IF;


        IF (
            to_jsonb(NEW) - ARRAY[
                'status',
                'failed_stage',
                'completed_at',
                'failed_at'
            ]
        )

        IS DISTINCT FROM

        (
            to_jsonb(OLD) - ARRAY[
                'status',
                'failed_stage',
                'completed_at',
                'failed_at'
            ]
        )
        THEN
            RAISE EXCEPTION
                'Voice generation run context is immutable';
        END IF;


        IF NEW.status = 'failed' THEN
            RETURN NEW;
        END IF;

    END IF;


    SELECT *
    INTO eligible

    FROM public.media_voice_generation_eligible_context

    WHERE generation_authorization_id =
        NEW.generation_authorization_id

        AND storyboard_id = NEW.storyboard_id;


    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Eligible voice generation authorization not found';
    END IF;


    IF NEW.authorization_snapshot IS DISTINCT FROM
        eligible.authorization_snapshot

        OR NEW.generation_version IS DISTINCT FROM
            eligible.generation_version

        OR NEW.expected_request_count IS DISTINCT FROM
            eligible.max_generation_requests

    THEN
        RAISE EXCEPTION
            'Voice generation authorization snapshot mismatch';
    END IF;


    IF TG_OP = 'UPDATE'

        AND NEW.status = 'completed'

    THEN

        IF NEW.execution_mode <> 'live_draft' THEN
            RAISE EXCEPTION
                'Controlled test run cannot complete successfully';
        END IF;


        SELECT

            COUNT(*)::INTEGER,

            COUNT(*) FILTER (
                WHERE q.status = 'completed'

                AND q.worker_claimed_at IS NOT NULL
            )::INTEGER,

            COUNT(a.id)::INTEGER

        INTO

            request_count,

            completed_request_count,

            verified_audio_count

        FROM public.media_voice_generation_requests q

        LEFT JOIN public.media_generated_voice_audio a

            ON a.voice_generation_request_id = q.id

            AND a.voice_generation_run_id =
                q.voice_generation_run_id

            AND a.generation_authorization_id =
                q.generation_authorization_id

            AND a.segment_id = q.segment_id

            AND a.narration_sha256 =
                q.narration_sha256

            AND a.audio_validation_passed = TRUE

            AND a.full_pcm_read_verified = TRUE

            AND a.review_status = 'pending_review'

            AND a.publication_authorized = FALSE

        WHERE q.voice_generation_run_id = NEW.id

            AND q.generation_authorization_id =
                NEW.generation_authorization_id;


        IF request_count <>
            NEW.expected_request_count

            OR completed_request_count <>
                NEW.expected_request_count

            OR verified_audio_count <>
                NEW.expected_request_count

        THEN
            RAISE EXCEPTION
                'All authorized narration requests and audio drafts must complete before run completion';
        END IF;

    END IF;


    RETURN NEW;

END;
$$;


CREATE TRIGGER trg_validate_media_voice_generation_run

BEFORE INSERT OR UPDATE OR DELETE

ON public.media_voice_generation_runs

FOR EACH ROW

EXECUTE FUNCTION
    public.validate_media_voice_generation_run();


REVOKE EXECUTE
ON FUNCTION public.validate_media_voice_generation_run()
FROM PUBLIC;



CREATE FUNCTION public.validate_media_voice_generation_request()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public, pg_temp
AS $$
DECLARE

    parent_run public.media_voice_generation_runs%ROWTYPE;

    candidate public.media_voice_request_candidates%ROWTYPE;

    existing_request_count INTEGER;

    completed_request_count INTEGER;

BEGIN

    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION
            'Narration request cannot be deleted';
    END IF;


    IF TG_OP = 'INSERT' THEN

        IF NEW.status <> 'running'

            OR NEW.worker_claimed_at IS NOT NULL
        THEN
            RAISE EXCEPTION
                'New narration request must be unclaimed and running';
        END IF;


        SELECT *
        INTO parent_run

        FROM public.media_voice_generation_runs

        WHERE id = NEW.voice_generation_run_id

            AND generation_authorization_id =
                NEW.generation_authorization_id

        FOR UPDATE;


    ELSE

        IF OLD.status <> 'running' THEN
            RAISE EXCEPTION
                'Terminal narration request is immutable';
        END IF;


        IF (

            to_jsonb(NEW) - ARRAY[
                'status',
                'worker_claimed_at',
                'failed_stage',
                'completed_at',
                'failed_at'
            ]

        )

        IS DISTINCT FROM

        (

            to_jsonb(OLD) - ARRAY[
                'status',
                'worker_claimed_at',
                'failed_stage',
                'completed_at',
                'failed_at'
            ]

        )
        THEN
            RAISE EXCEPTION
                'Narration request payload is immutable';
        END IF;


        IF NEW.status = 'failed' THEN

            IF NEW.worker_claimed_at IS DISTINCT FROM
                OLD.worker_claimed_at
            THEN
                RAISE EXCEPTION
                    'Worker claim cannot be modified';
            END IF;

            RETURN NEW;

        ELSIF NEW.status = 'running' THEN

            IF OLD.worker_claimed_at IS NOT NULL

                OR NEW.worker_claimed_at IS NULL

                OR (
                    to_jsonb(NEW) - 'worker_claimed_at'
                )

                IS DISTINCT FROM

                (
                    to_jsonb(OLD) - 'worker_claimed_at'
                )

            THEN
                RAISE EXCEPTION
                    'Invalid or repeated worker claim';
            END IF;

        ELSIF NEW.status = 'completed' THEN

            IF OLD.worker_claimed_at IS NULL

                OR NEW.worker_claimed_at IS DISTINCT FROM
                    OLD.worker_claimed_at

            THEN
                RAISE EXCEPTION
                    'Completed narration requires an immutable worker claim';
            END IF;

        ELSE

            RAISE EXCEPTION
                'Invalid narration request status transition';

        END IF;


        SELECT *
        INTO parent_run

        FROM public.media_voice_generation_runs

        WHERE id = NEW.voice_generation_run_id

            AND generation_authorization_id =
                NEW.generation_authorization_id;

    END IF;


    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Narration generation run not found';
    END IF;


    IF parent_run.status <> 'running'

        OR parent_run.execution_mode <> 'live_draft'

    THEN
        RAISE EXCEPTION
            'Narration request requires a running live draft';
    END IF;


    IF NOT EXISTS (

        SELECT 1

        FROM public.media_voice_generation_eligible_context e

        WHERE e.generation_authorization_id =
            parent_run.generation_authorization_id

            AND e.storyboard_id =
                parent_run.storyboard_id

            AND e.authorization_snapshot =
                parent_run.authorization_snapshot

    )
    THEN
        RAISE EXCEPTION
            'Narration run authorization is no longer eligible';
    END IF;


    SELECT *
    INTO candidate

    FROM public.media_voice_request_candidates

    WHERE generation_authorization_id =
        NEW.generation_authorization_id

        AND segment_id = NEW.segment_id;


    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Authorized narration segment not found';
    END IF;


    IF NEW.sequence_number IS DISTINCT FROM
        candidate.sequence_number

        OR NEW.scene_id IS DISTINCT FROM
            candidate.scene_id

        OR NEW.narration_text IS DISTINCT FROM
            candidate.narration_text

        OR NEW.narration_sha256 IS DISTINCT FROM
            candidate.narration_sha256

        OR NEW.estimated_duration_ms IS DISTINCT FROM
            candidate.estimated_duration_ms

        OR NEW.request_payload IS DISTINCT FROM
            candidate.request_payload

    THEN
        RAISE EXCEPTION
            'Unauthorized narration segment or request payload mismatch';
    END IF;


    IF TG_OP = 'INSERT' THEN

        SELECT

            COUNT(*)::INTEGER,

            COUNT(*) FILTER (
                WHERE status = 'completed'
            )::INTEGER

        INTO

            existing_request_count,

            completed_request_count

        FROM public.media_voice_generation_requests

        WHERE voice_generation_run_id =
            NEW.voice_generation_run_id;


        IF NEW.sequence_number >
            parent_run.expected_request_count

            OR NEW.sequence_number <>
                existing_request_count + 1

            OR completed_request_count <>
                existing_request_count

        THEN
            RAISE EXCEPTION
                'Narration requests must be reserved in completed segment order';
        END IF;

    END IF;


    IF TG_OP = 'UPDATE'

        AND NEW.status = 'completed'

    THEN

        IF NOT EXISTS (

            SELECT 1

            FROM public.media_generated_voice_audio a

            WHERE a.voice_generation_request_id =
                NEW.id

                AND a.voice_generation_run_id =
                    NEW.voice_generation_run_id

                AND a.generation_authorization_id =
                    NEW.generation_authorization_id

                AND a.segment_id = NEW.segment_id

                AND a.narration_sha256 =
                    NEW.narration_sha256

                AND a.audio_validation_passed = TRUE

                AND a.full_pcm_read_verified = TRUE

                AND a.publication_authorized = FALSE

        )
        THEN
            RAISE EXCEPTION
                'Narration audio must be persisted before request completion';
        END IF;

    END IF;


    RETURN NEW;

END;
$$;


CREATE TRIGGER trg_validate_media_voice_generation_request

BEFORE INSERT OR UPDATE OR DELETE

ON public.media_voice_generation_requests

FOR EACH ROW

EXECUTE FUNCTION
    public.validate_media_voice_generation_request();


REVOKE EXECUTE
ON FUNCTION public.validate_media_voice_generation_request()
FROM PUBLIC;



CREATE FUNCTION public.validate_media_generated_voice_audio()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public, pg_temp
AS $$
DECLARE

    parent_run public.media_voice_generation_runs%ROWTYPE;

    reserved_request public.media_voice_generation_requests%ROWTYPE;

BEGIN

    IF TG_OP <> 'INSERT' THEN
        RAISE EXCEPTION
            'Generated narration audio is immutable';
    END IF;


    SELECT *
    INTO parent_run

    FROM public.media_voice_generation_runs

    WHERE id = NEW.voice_generation_run_id

        AND generation_authorization_id =
            NEW.generation_authorization_id

    FOR SHARE;


    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Audio generation run not found';
    END IF;


    IF parent_run.status <> 'running'

        OR parent_run.execution_mode <> 'live_draft'

        OR NEW.n8n_execution_id IS DISTINCT FROM
            parent_run.n8n_execution_id

    THEN
        RAISE EXCEPTION
            'Audio generation execution context mismatch';
    END IF;


    SELECT *
    INTO reserved_request

    FROM public.media_voice_generation_requests

    WHERE id = NEW.voice_generation_request_id

        AND voice_generation_run_id =
            NEW.voice_generation_run_id

        AND generation_authorization_id =
            NEW.generation_authorization_id

        AND segment_id = NEW.segment_id

    FOR SHARE;


    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Reserved narration request not found';
    END IF;


    IF reserved_request.status <> 'running'

        OR reserved_request.worker_claimed_at IS NULL

        OR NEW.created_at <
            reserved_request.worker_claimed_at

    THEN
        RAISE EXCEPTION
            'Audio persistence requires a claimed running request';
    END IF;


    IF NEW.narration_sha256 IS DISTINCT FROM
        reserved_request.narration_sha256

    THEN
        RAISE EXCEPTION
            'Generated audio narration fingerprint mismatch';
    END IF;


    IF NOT (

        reserved_request.request_payload @>
            jsonb_build_object(

                'provider', NEW.provider,

                'model_id', NEW.model_id,

                'model_sha256', NEW.model_sha256,

                'voices_sha256', NEW.voices_sha256,

                'voice_id', NEW.voice_id,

                'language_code', NEW.language_code,

                'speed', NEW.speed,

                'audio_mime_type', NEW.audio_mime_type,

                'audio_encoding', NEW.audio_encoding,

                'sample_rate_hz', NEW.sample_rate_hz,

                'channel_count', NEW.channel_count,

                'bits_per_sample', NEW.bits_per_sample,

                'voice_generation_authorized', TRUE,

                'paid_usage_authorized', FALSE,

                'automatic_retries_authorized', FALSE,

                'voice_cloning_authorized', FALSE,

                'rendering_authorized', FALSE,

                'automatic_dispatch_authorized', FALSE,

                'publication_authorized', FALSE
            )
    )
    THEN
        RAISE EXCEPTION
            'Generated audio differs from authorized TTS configuration';
    END IF;


    IF NOT EXISTS (

        SELECT 1

        FROM public.media_voice_generation_eligible_context e

        WHERE e.generation_authorization_id =
            parent_run.generation_authorization_id

            AND e.authorization_snapshot =
                parent_run.authorization_snapshot

    )
    THEN
        RAISE EXCEPTION
            'Generated audio authorization snapshot mismatch';
    END IF;


    RETURN NEW;

END;
$$;


CREATE TRIGGER trg_validate_media_generated_voice_audio

BEFORE INSERT OR UPDATE OR DELETE

ON public.media_generated_voice_audio

FOR EACH ROW

EXECUTE FUNCTION
    public.validate_media_generated_voice_audio();


REVOKE EXECUTE
ON FUNCTION public.validate_media_generated_voice_audio()
FROM PUBLIC;



CREATE FUNCTION public.claim_media_voice_request(

    p_request_id UUID,

    p_execution_id TEXT

)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, pg_temp
AS $$
DECLARE

    selected_run_id UUID;

    parent_run public.media_voice_generation_runs%ROWTYPE;

    claimed_request public.media_voice_generation_requests%ROWTYPE;

BEGIN

    IF p_request_id IS NULL

        OR p_execution_id IS NULL

        OR p_execution_id !~ '^[0-9]{1,32}$'

    THEN
        RETURN NULL;
    END IF;


    SELECT q.voice_generation_run_id

    INTO selected_run_id

    FROM public.media_voice_generation_requests q

    WHERE q.id = p_request_id;


    IF NOT FOUND THEN
        RETURN NULL;
    END IF;


    SELECT *

    INTO parent_run

    FROM public.media_voice_generation_runs

    WHERE id = selected_run_id

        AND n8n_execution_id = p_execution_id

        AND execution_mode = 'live_draft'

        AND status = 'running'

    FOR UPDATE;


    IF NOT FOUND THEN
        RETURN NULL;
    END IF;


    IF NOT EXISTS (

        SELECT 1

        FROM public.media_voice_generation_eligible_context e

        WHERE e.generation_authorization_id =
            parent_run.generation_authorization_id

            AND e.storyboard_id =
                parent_run.storyboard_id

            AND e.authorization_snapshot =
                parent_run.authorization_snapshot

            AND e.voice_generation_authorized = TRUE

            AND e.paid_usage_authorized = FALSE

            AND e.automatic_retries_authorized = FALSE

            AND e.voice_cloning_authorized = FALSE

            AND e.publication_authorized = FALSE

    )
    THEN
        RETURN NULL;
    END IF;


    UPDATE public.media_voice_generation_requests

    SET worker_claimed_at =
        GREATEST(NOW(), created_at)

    WHERE id = p_request_id

        AND voice_generation_run_id =
            parent_run.id

        AND generation_authorization_id =
            parent_run.generation_authorization_id

        AND status = 'running'

        AND worker_claimed_at IS NULL

    RETURNING *

    INTO claimed_request;


    IF NOT FOUND THEN
        RETURN NULL;
    END IF;


    RETURN jsonb_build_object(

        'voice_generation_request_id',
            claimed_request.id,

        'voice_generation_run_id',
            claimed_request.voice_generation_run_id,

        'generation_authorization_id',
            claimed_request.generation_authorization_id,

        'n8n_execution_id',
            parent_run.n8n_execution_id,

        'execution_mode',
            parent_run.execution_mode,

        'worker_claimed', TRUE,

        'sequence_number',
            claimed_request.sequence_number,

        'scene_id',
            claimed_request.scene_id,

        'segment_id',
            claimed_request.segment_id,

        'narration_text',
            claimed_request.narration_text,

        'narration_sha256',
            claimed_request.narration_sha256,

        'provider',
            claimed_request.request_payload->'provider',

        'model_id',
            claimed_request.request_payload->'model_id',

        'model_sha256',
            claimed_request.request_payload->'model_sha256',

        'voices_sha256',
            claimed_request.request_payload->'voices_sha256',

        'voice_id',
            claimed_request.request_payload->'voice_id',

        'language_code',
            claimed_request.request_payload->'language_code',

        'speed',
            claimed_request.request_payload->'speed'
    );

END;
$$;


REVOKE EXECUTE
ON FUNCTION public.claim_media_voice_request(
    UUID,
    TEXT
)
FROM PUBLIC;


COMMIT;
