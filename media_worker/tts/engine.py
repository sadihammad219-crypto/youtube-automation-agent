from pathlib import Path
import base64
import hashlib
import io
import time
import wave

import numpy as np
import onnxruntime as ort
import soundfile as sf

from kokoro_onnx import Kokoro


PROVIDER = "local_kokoro"
MODEL_ID = "kokoro-82m-v1.0-onnx-int8"
VOICE_ID = "af_heart"
LANGUAGE_CODE = "en-us"
SPEED = 1.0
SAMPLE_RATE = 24000

MODEL_SHA256 = (
    "ae315a79b623f244700e4afb9246c46a260"
    "66782e049ba174bf3ba433970ee9c"
)

VOICES_SHA256 = (
    "bca610b8308e8d99f32e6fe4197e7ec016"
    "79264efed0cac9140fe9c29f1fbf7d"
)

MAX_TEXT_LENGTH = 1000
MAX_AUDIO_SECONDS = 60


def file_sha256(path: Path) -> str:
    with path.open("rb") as file:
        return hashlib.file_digest(file, "sha256").hexdigest()


class KokoroEngine:

    def __init__(self, model_dir: Path):
        model_path = model_dir / "kokoro-v1.0.int8.onnx"
        voices_path = model_dir / "voices-v1.0.bin"

        if file_sha256(model_path) != MODEL_SHA256:
            raise RuntimeError("Model integrity check failed")

        if file_sha256(voices_path) != VOICES_SHA256:
            raise RuntimeError("Voice integrity check failed")

        options = ort.SessionOptions()
        options.intra_op_num_threads = 2
        options.inter_op_num_threads = 1

        self.session = ort.InferenceSession(
            str(model_path),
            sess_options=options,
            providers=["CPUExecutionProvider"]
        )

        if self.session.get_providers() != ["CPUExecutionProvider"]:
            raise RuntimeError("Invalid execution provider")

        self.kokoro = Kokoro.from_session(
            self.session,
            str(voices_path)
        )

    def generate(self, narration: str) -> dict:

        if (
            not isinstance(narration, str)
            or not narration.strip()
            or len(narration) > MAX_TEXT_LENGTH
        ):
            raise ValueError("Invalid narration")

        narration_sha256 = hashlib.sha256(
            narration.encode("utf-8")
        ).hexdigest()

        start = time.perf_counter()

        samples, sample_rate = self.kokoro.create(
            narration,
            voice=VOICE_ID,
            speed=SPEED,
            lang=LANGUAGE_CODE
        )

        inference_ms = round(
            (time.perf_counter() - start) * 1000
        )

        samples = np.asarray(samples)

        if sample_rate != SAMPLE_RATE:
            raise ValueError("Invalid sample rate")

        if samples.ndim != 1 or samples.size == 0:
            raise ValueError("Invalid audio shape")

        if not np.isfinite(samples).all():
            raise ValueError("Invalid audio samples")

        peak = float(np.max(np.abs(samples)))

        if peak <= 0.001:
            raise ValueError("Silent audio")

        if peak > 1.0:
            raise ValueError("Audio clipping risk")

        frame_count = int(samples.size)
        duration = frame_count / sample_rate

        if not 0.25 <= duration <= MAX_AUDIO_SECONDS:
            raise ValueError("Invalid audio duration")

        buffer = io.BytesIO()

        sf.write(
            buffer,
            samples,
            sample_rate,
            subtype="PCM_16",
            format="WAV"
        )

        audio_bytes = buffer.getvalue()

        with wave.open(io.BytesIO(audio_bytes), "rb") as wav:
            if (
                wav.getnchannels() != 1
                or wav.getsampwidth() != 2
                or wav.getframerate() != SAMPLE_RATE
                or wav.getnframes() != frame_count
                or wav.getcomptype() != "NONE"
            ):
                raise ValueError("WAV metadata mismatch")

            pcm = wav.readframes(frame_count)

            if len(pcm) != frame_count * 2:
                raise ValueError("Incomplete WAV audio")

        return {
            "provider": PROVIDER,
            "model_id": MODEL_ID,
            "model_sha256": MODEL_SHA256,
            "voices_sha256": VOICES_SHA256,
            "voice_id": VOICE_ID,
            "language_code": LANGUAGE_CODE,
            "speed": SPEED,
            "narration_sha256": narration_sha256,
            "audio_base64": base64.b64encode(
                audio_bytes
            ).decode("ascii"),
            "audio_sha256": hashlib.sha256(
                audio_bytes
            ).hexdigest(),
            "audio_mime_type": "audio/wav",
            "audio_encoding": "pcm_s16le",
            "sample_rate_hz": SAMPLE_RATE,
            "channel_count": 1,
            "bits_per_sample": 16,
            "frame_count": frame_count,
            "duration_ms": (
                frame_count * 1000 + SAMPLE_RATE // 2
            ) // SAMPLE_RATE,
            "byte_count": len(audio_bytes),
            "inference_ms": inference_ms,
            "audio_peak": round(peak, 6),
            "audio_validation_passed": True,
            "full_pcm_read_verified": True,
            "human_audio_review_required": True,
            "asset_licensing_verified": False,
            "rendering_authorized": False,
            "publication_authorized": False
        }
