"""Brains API. Lyrics in, a gloss out, with the model limitation left visible."""

from __future__ import annotations

import logging
import os
from typing import Literal

from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field, field_validator

from app import __version__
from app.config import MODEL_ROLE, load_local_env, model_id
from app.engine import health_detail, resolve_mode, translate
from app.inference import InferenceError
from app.languages import LANGUAGES, get_language
from app.sample_bank import load_sample

load_local_env()

logging.basicConfig(level=logging.INFO, format="%(levelname)s %(name)s: %(message)s")
logger = logging.getLogger("brains")

app = FastAPI(
    title="Brains",
    version=__version__,
    summary="Lyric glosses across South Africa's official languages.",
    description=(
        "Brains asks MzansiLM 125M (uctnlp/mzansilm-125m), a base pretrained decoder, "
        "to continue a few-shot gloss pattern. It is not an instruction-tuned translator. "
        "Without HF_TOKEN the API returns a demo gloss and says so."
    ),
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)


class TranslateRequest(BaseModel):
    lyrics: str = Field(min_length=1, max_length=4000)
    source_lang: str = Field(min_length=2, max_length=8)
    target_lang: str = Field(min_length=2, max_length=8)
    force_mode: Literal["stub", "hf", "local"] | None = None

    @field_validator("lyrics")
    @classmethod
    def lyrics_not_blank(cls, value: str) -> str:
        stripped = value.strip()
        if not stripped:
            raise ValueError("Lyrics are empty")
        return stripped

    @field_validator("source_lang", "target_lang")
    @classmethod
    def language_code(cls, value: str) -> str:
        return value.strip().lower()

    @field_validator("force_mode", mode="before")
    @classmethod
    def blank_mode_is_none(cls, value: object) -> object:
        if isinstance(value, str):
            stripped = value.strip().lower()
            return None if stripped == "" else stripped
        return value


class GlossRow(BaseModel):
    source: str
    gloss: str


class TranslateResponse(BaseModel):
    original: str
    translation: str
    source_lang: str
    source_name: str
    target_lang: str
    target_name: str
    mode: str
    model: str
    disclaimer: str
    rows: list[GlossRow]


class HealthResponse(BaseModel):
    ok: bool
    mode: str
    model: str
    model_role: str
    hf_token_configured: bool
    detail: str


@app.get("/")
def root() -> dict[str, str]:
    return {"name": "Brains", "health": "/api/health", "docs": "/docs"}


@app.get("/api/health", response_model=HealthResponse)
def health() -> HealthResponse:
    mode = resolve_mode(None)
    return HealthResponse(
        ok=True,
        mode=mode,
        model=model_id(),
        model_role=MODEL_ROLE,
        hf_token_configured=bool(os.environ.get("HF_TOKEN", "").strip()),
        detail=health_detail(mode),
    )


@app.get("/api/languages")
def languages() -> list[dict[str, str]]:
    return [{"code": lang.code, "name": lang.name} for lang in LANGUAGES]


@app.get("/api/sample")
def sample() -> dict[str, str]:
    data = load_sample()
    return {
        "title": data["title"],
        "note": data["note"],
        "source_lang": data["source_lang"],
        "target_lang": data["target_lang"],
        "lyrics": data["lyrics"],
    }


@app.post("/api/translate", response_model=TranslateResponse)
def translate_lyrics(body: TranslateRequest) -> dict:
    try:
        source = get_language(body.source_lang)
        target = get_language(body.target_lang)
    except KeyError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    if source.code == target.code:
        raise HTTPException(status_code=400, detail="Pick two different languages.")
    logger.info(
        "translate mode=%s %s->%s chars=%s",
        body.force_mode or resolve_mode(None),
        source.code,
        target.code,
        len(body.lyrics),
    )
    try:
        return translate(body.lyrics, source, target, body.force_mode)
    except InferenceError as exc:
        raise HTTPException(status_code=exc.status_code, detail=exc.message) from exc
