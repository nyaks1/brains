"""Call MzansiLM through Hugging Face Inference, or load it locally.

Local generation strips the trailing EOS the tokenizer appends. The model card
warns that leaving it on stops the continuation immediately. Remote inference
does that stripping on Hugging Face's side, so an empty continuation is reported
instead of being papered over.
"""

from __future__ import annotations

import inspect
import os
import re
import threading
import unicodedata
from typing import Any

from app.config import model_id

_TOKEN_RE = re.compile(r"hf_[A-Za-z0-9]+")
_local_lock = threading.Lock()
_local_cache: dict[str, Any] = {}


class InferenceError(Exception):
    def __init__(self, message: str, status_code: int = 502) -> None:
        super().__init__(message)
        self.status_code = status_code
        self.message = message


def _public_error(exc: Exception) -> str:
    text = str(exc).strip() or exc.__class__.__name__
    token = os.environ.get("HF_TOKEN", "").strip()
    if token:
        text = text.replace(token, "[token]")
    text = _TOKEN_RE.sub("[token]", text)
    return text[:500]


def _status_from(exc: Exception) -> int | None:
    response = getattr(exc, "response", None)
    code = getattr(response, "status_code", None)
    return code if isinstance(code, int) else None


def _as_text(raw: object) -> str:
    if raw is None:
        return ""
    if isinstance(raw, str):
        return raw
    if isinstance(raw, list):
        return _as_text(raw[0]) if raw else ""
    if isinstance(raw, dict):
        for key in ("generated_text", "text"):
            value = raw.get(key)
            if isinstance(value, str):
                return value
        return ""
    generated = getattr(raw, "generated_text", None)
    if isinstance(generated, str):
        return generated
    return str(raw)


def _hf_message(exc: Exception) -> str:
    code = _status_from(exc)
    if code in (401, 403):
        return "Hugging Face rejected HF_TOKEN. Check the token and try again."
    if code == 404:
        return (
            "Hugging Face Inference has no public route for this model. "
            "MzansiLM is endpoints-compatible: set HF_BASE_URL to a dedicated endpoint, "
            "or run local mode. Demo gloss still works without a model."
        )
    if code in (503, 429):
        return (
            "The Hugging Face model endpoint is loading or busy. "
            "Wait a moment and try again, or use demo gloss."
        )
    return "Hugging Face did not return a gloss. " + _public_error(exc)


def _allow(signature: inspect.Signature, name: str) -> bool:
    if name in signature.parameters:
        return True
    return any(param.kind == inspect.Parameter.VAR_KEYWORD for param in signature.parameters.values())


def hf_generate(prompt: str, max_new_tokens: int) -> str:
    token = os.environ.get("HF_TOKEN", "").strip()
    if not token:
        raise InferenceError(
            "HF_TOKEN is not set, so Brains cannot call Hugging Face. "
            "Export a read token, or use demo mode.",
            status_code=400,
        )
    try:
        from huggingface_hub import InferenceClient

        client_signature = inspect.signature(InferenceClient)
        kwargs: dict[str, Any] = {}
        if _allow(client_signature, "timeout"):
            kwargs["timeout"] = 90
        if _allow(client_signature, "api_key"):
            kwargs["api_key"] = token
        elif _allow(client_signature, "token"):
            kwargs["token"] = token
        base_url = os.environ.get("HF_BASE_URL", "").strip()
        provider = os.environ.get("HF_PROVIDER", "hf-inference").strip()
        if base_url and _allow(client_signature, "base_url"):
            kwargs["base_url"] = base_url
        elif provider and _allow(client_signature, "provider"):
            kwargs["provider"] = provider
        if _allow(client_signature, "model"):
            kwargs["model"] = model_id()
        client = InferenceClient(**kwargs)

        method = client.text_generation
        method_signature = inspect.signature(method)
        call: dict[str, Any] = {}
        if _allow(method_signature, "max_new_tokens"):
            call["max_new_tokens"] = max_new_tokens
        if _allow(method_signature, "return_full_text"):
            call["return_full_text"] = False
        if _allow(method_signature, "do_sample"):
            call["do_sample"] = False
        if _allow(method_signature, "stop"):
            call["stop"] = ["\n\n", "\n["]
        if _allow(method_signature, "model"):
            call["model"] = model_id()
        raw = method(prompt, **call)
    except InferenceError:
        raise
    except Exception as exc:
        code = _status_from(exc) or 502
        if code in (401, 403):
            mapped = 401
        elif code == 404:
            mapped = 404
        elif code in (503, 429):
            mapped = 503
        else:
            mapped = 502
        raise InferenceError(_hf_message(exc), status_code=mapped) from exc
    return _as_text(raw)


def _transformers_hint() -> str:
    try:
        from importlib.metadata import version

        current = version("transformers")
    except Exception:
        return "Install transformers>=4.52.4,<5 (see docs/MODEL.md)."
    major_text = current.split(".", 1)[0]
    if major_text.isdigit() and int(major_text) >= 5:
        return (
            f"Installed transformers {current} rejects this checkpoint's head_dim. "
            "Pin transformers>=4.52.4,<5, or call "
            "sallm.models.llama_compatibility.register_llama_compatibility() before loading."
        )
    return f"Installed transformers {current}."


def _device(torch: Any) -> str:
    if torch.cuda.is_available():
        return "cuda"
    mps = getattr(torch.backends, "mps", None)
    if mps is not None and mps.is_available():
        return "mps"
    return "cpu"


def local_generate(prompt: str, max_new_tokens: int) -> str:
    try:
        import torch
        from transformers import AutoModelForCausalLM, AutoTokenizer
    except Exception as exc:
        raise InferenceError(
            "Local inference needs torch and transformers>=4.52.4,<5. "
            "pip install -r backend/requirements-local.txt. "
            + _transformers_hint()
            + " "
            + _public_error(exc),
            status_code=503,
        ) from exc

    model_name = model_id()
    try:
        with _local_lock:
            if _local_cache.get("model_name") != model_name:
                token = os.environ.get("HF_TOKEN", "").strip() or None
                tokenizer = AutoTokenizer.from_pretrained(model_name, token=token)
                model = AutoModelForCausalLM.from_pretrained(model_name, token=token)
                model.to(_device(torch))
                model.eval()
                _local_cache["model_name"] = model_name
                _local_cache["tokenizer"] = tokenizer
                _local_cache["model"] = model
            tokenizer = _local_cache["tokenizer"]
            model = _local_cache["model"]

        device = next(model.parameters()).device
        inputs = tokenizer(prompt, return_tensors="pt")
        # The tokenizer wraps a single input as [BOS] text [EOS]. Drop the
        # trailing EOS so generate continues the prompt instead of stopping.
        eos_id = tokenizer.eos_token_id
        input_ids = inputs["input_ids"]
        if eos_id is not None and input_ids.shape[-1] > 1 and int(input_ids[0, -1]) == eos_id:
            inputs = {key: value[:, :-1] for key, value in inputs.items()}
        inputs = {key: value.to(device) for key, value in inputs.items()}
        prompt_length = int(inputs["input_ids"].shape[-1])
        pad_id = tokenizer.pad_token_id if tokenizer.pad_token_id is not None else eos_id
        with torch.no_grad():
            output = model.generate(
                **inputs,
                max_new_tokens=max_new_tokens,
                do_sample=False,
                eos_token_id=eos_id,
                pad_token_id=pad_id,
            )
        new_tokens = output[0][prompt_length:]
        text = tokenizer.decode(new_tokens, skip_special_tokens=True)
    except InferenceError:
        raise
    except Exception as exc:
        raise InferenceError(
            "Could not run MzansiLM locally. " + _transformers_hint() + " " + _public_error(exc),
            status_code=503,
        ) from exc
    return unicodedata.normalize("NFC", text)
