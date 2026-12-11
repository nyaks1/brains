"""Choose demo gloss, Hugging Face, or a local MzansiLM load."""

from __future__ import annotations

import os

from app.config import model_id
from app.inference import InferenceError
from app.languages import Language
from app.prompting import build_prompt, clean_continuation, new_token_budget
from app.stub import stub_gloss

_MODES = {"stub", "hf", "local"}

_HF_DISCLAIMER = (
    "Continued by MzansiLM 125M (UCT NLP), a base pretrained model, from a few-shot pattern. "
    "This is not a fine-tuned translation. Treat it as a rough gloss and keep the original beside it."
)

_LOCAL_DISCLAIMER = (
    "Continued locally by MzansiLM 125M (UCT NLP), a base pretrained model. "
    "This is not a fine-tuned translation. Treat it as a rough gloss and keep the original beside it."
)

_EMPTY_DISCLAIMER = (
    "MzansiLM returned an empty continuation. Its tokenizer adds a trailing end-of-sequence "
    "token that can stop a remote server before any gloss is produced. Try again, use demo gloss, "
    "or run local mode, where Brains strips that token before generate. See docs/MODEL.md."
)


def resolve_mode(force: str | None) -> str:
    if force in _MODES:
        return force
    configured = os.environ.get("BRAINS_INFERENCE_MODE", "auto").strip().lower() or "auto"
    if configured in _MODES:
        return configured
    if os.environ.get("HF_TOKEN", "").strip():
        return "hf"
    return "stub"


def health_detail(mode: str) -> str:
    token_set = bool(os.environ.get("HF_TOKEN", "").strip())
    if mode == "hf":
        return (
            "Translate will call MzansiLM on Hugging Face. "
            "The result is a text continuation, not a fine-tuned translation."
        )
    if mode == "local":
        return (
            "Translate will load MzansiLM on this machine. "
            "The result is a text continuation, not a fine-tuned translation."
        )
    if token_set:
        return (
            "Demo gloss is forced, even though HF_TOKEN is set. "
            "MzansiLM is a base language model, not a fine-tuned translator."
        )
    return (
        "Demo gloss is on. MzansiLM is not called until HF_TOKEN is set or local mode is selected. "
        "The model is a base language model, not a fine-tuned translator."
    )


def aligned_rows(original: str, translation: str) -> list[dict[str, str]]:
    source_lines = [line.strip() for line in original.splitlines() if line.strip()]
    gloss_lines = [line.strip() for line in translation.splitlines() if line.strip()]
    if not source_lines or len(source_lines) != len(gloss_lines):
        return []
    return [{"source": src, "gloss": gloss} for src, gloss in zip(source_lines, gloss_lines, strict=True)]


def translate(lyrics: str, source: Language, target: Language, force_mode: str | None) -> dict:
    mode = resolve_mode(force_mode)
    align = True
    if mode == "stub":
        stub = stub_gloss(lyrics, source, target)
        translation = stub.translation
        disclaimer = stub.disclaimer
        align = stub.align
    else:
        prompt = build_prompt(lyrics, source, target)
        budget = new_token_budget(lyrics)
        # Imported here so tests can replace the generator before a request.
        if mode == "hf":
            from app.inference import hf_generate

            raw = hf_generate(prompt, budget)
        else:
            from app.inference import local_generate

            raw = local_generate(prompt, budget)
        translation = clean_continuation(raw, prompt)
        if not translation:
            raise InferenceError(_EMPTY_DISCLAIMER, status_code=502)
        disclaimer = _HF_DISCLAIMER if mode == "hf" else _LOCAL_DISCLAIMER

    return {
        "original": lyrics,
        "translation": translation,
        "source_lang": source.code,
        "source_name": source.name,
        "target_lang": target.code,
        "target_name": target.name,
        "mode": mode,
        "model": model_id(),
        "disclaimer": disclaimer,
        "rows": aligned_rows(lyrics, translation) if align else [],
    }
