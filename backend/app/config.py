"""Paths, model id, and a tiny .env loader."""

from __future__ import annotations

import os
from pathlib import Path

MODEL_ID = "uctnlp/mzansilm-125m"
MODEL_ROLE = "base-decoder-lm"


def repo_root() -> Path:
    return Path(__file__).resolve().parents[2]


def model_id() -> str:
    configured = os.environ.get("HF_MODEL_ID", "").strip()
    return configured or MODEL_ID


def load_local_env() -> None:
    """Load repo-root `.env` without overriding variables already in the environment."""
    path = repo_root() / ".env"
    if not path.is_file():
        return
    for raw in path.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        key = key.strip()
        if not key or key[0].isdigit() or not key.replace("_", "").isalnum():
            continue
        value = value.strip()
        if len(value) >= 2 and value[0] == value[-1] and value[0] in {'"', "'"}:
            value = value[1:-1]
        os.environ.setdefault(key, value)
