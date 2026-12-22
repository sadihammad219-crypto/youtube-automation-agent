import hashlib
import os
import re
import secrets
import threading

from contextlib import asynccontextmanager
from pathlib import Path
from typing import Annotated
from uuid import UUID

import psycopg

from fastapi import FastAPI, Depends, HTTPException
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from pydantic import BaseModel, ConfigDict, Field

from engine import (
    KokoroEngine,
    PROVIDER,
    MODEL_ID,
    MODEL_SHA256,
    VOICES_SHA256,
    VOICE_ID,
    LANGUAGE_CODE,
    SPEED,
    SAMPLE_RATE
)


auth_scheme = HTTPBearer(auto_error=False)
generation_lock = threading.BoundedSemaphore(1)


@asynccontextmanager
async def lifespan(app: FastAPI):

    token = os.environ.get("TTS_WORKER_TOKEN", "")

    if not re.fullmatch(r"[a-f0-9]{64}", token):
        raise RuntimeError("Invalid worker authentication configuration")

    if not os.environ.get("TTS_WORKER_DB_PASSWORD"):
        raise RuntimeError("Missing worker database credential")

    app.state.token = token

    app.state.engine = KokoroEngine(
        Path(os.environ.get("TTS_MODEL_DIR", "/models"))
    )

    yield


app = FastAPI(
    title="Local Narration Worker",
    lifespan=lifespan,
    docs_url=None,
    redoc_url=None,
    openapi_url=None
)


class NarrationRequest(BaseModel):

    model_config = ConfigDict(extra="forbid")

    voice_generation_request_id: UUID

    n8n_execution_id: str = Field(
        pattern=r"^[0-9]{1,32}$"
    )


def authenticate(
    credentials: Annotated[
        HTTPAuthorizationCredentials | None,
        Depends(auth_scheme)
    ]
):
    if (
        credentials is None
        or credentials.scheme.lower() != "bearer"
        or not re.fullmatch(
            r"[a-f0-9]{64}",
            credentials.credentials
        )
        or not secrets.compare_digest(
            credentials.credentials,
            app.state.token
        )
    ):
        raise HTTPException(
            status_code=401,
            detail="Worker authentication failed"
        )


def claim_request(request: NarrationRequest):

    with psycopg.connect(
        host=os.environ.get("TTS_DB_HOST", "postgres"),
        port=5432,
        dbname="youtube_agent_app",
        user="youtube_tts_worker",
        password=os.environ["TTS_WORKER_DB_PASSWORD"],
        connect_timeout=5,
        options="-c statement_timeout=5000"
    ) as connection:

        with connection.cursor() as cursor:

            cursor.execute(
                """
                SELECT public.claim_media_voice_request(
                    %s::UUID,
                    %s::TEXT
                )
                """,
                (
                    request.voice_generation_request_id,
                    request.n8n_execution_id
                )
            )

            row = cursor.fetchone()

            return row[0] if row else None


def verify_claim(claim, request: NarrationRequest):

    if not isinstance(claim, dict):
        raise ValueError("Invalid or unavailable reservation")

    expected = {
        "voice_generation_request_id": str(
            request.voice_generation_request_id
        ),
        "n8n_execution_id": request.n8n_execution_id,
        "provider": PROVIDER,
        "model_id": MODEL_ID,
        "model_sha256": MODEL_SHA256,
        "voices_sha256": VOICES_SHA256,
        "voice_id": VOICE_ID,
        "language_code": LANGUAGE_CODE,
        "speed": SPEED,
        "execution_mode": "live_draft",
        "worker_claimed": True
    }

    for key, value in expected.items():
        if claim.get(key) != value:
            raise ValueError("Reservation context mismatch")

    for field in (
        "voice_generation_run_id",
        "generation_authorization_id"
    ):
        UUID(str(claim[field]))

    narration = claim.get("narration_text")

    if not isinstance(narration, str) or not narration.strip():
        raise ValueError("Invalid stored narration")

    fingerprint = hashlib.sha256(
        narration.encode("utf-8")
    ).hexdigest()

    if fingerprint != claim.get("narration_sha256"):
        raise ValueError("Narration fingerprint mismatch")

    return narration


@app.get("/health")
def health():
    return {
        "status": "ready",
        "provider": PROVIDER,
        "model_id": MODEL_ID,
        "sample_rate_hz": SAMPLE_RATE,
        "execution_provider": "CPUExecutionProvider"
    }


@app.post(
    "/v1/narration",
    dependencies=[Depends(authenticate)]
)
def generate_narration(request: NarrationRequest):

    if not generation_lock.acquire(blocking=False):
        raise HTTPException(
            status_code=429,
            detail="Narration worker is busy"
        )

    try:
        try:
            claim = claim_request(request)
        except psycopg.Error:
            raise HTTPException(
                status_code=503,
                detail="Database reservation unavailable"
            ) from None

        try:
            narration = verify_claim(claim, request)
        except (ValueError, TypeError, KeyError):
            raise HTTPException(
                status_code=409,
                detail="Narration reservation rejected"
            ) from None

        try:
            result = app.state.engine.generate(narration)
        except Exception:
            raise HTTPException(
                status_code=500,
                detail="Local narration generation failed"
            ) from None

        return {
            "voice_generation_request_id": str(
                request.voice_generation_request_id
            ),
            "voice_generation_run_id":
                claim["voice_generation_run_id"],
            "generation_authorization_id":
                claim["generation_authorization_id"],
            "n8n_execution_id":
                request.n8n_execution_id,
            **result
        }

    finally:
        generation_lock.release()
