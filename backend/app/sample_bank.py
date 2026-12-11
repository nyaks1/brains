"""Bundled demo verse. The English side is a human gloss, not model output."""

from __future__ import annotations

import json
from functools import lru_cache

from app.config import repo_root

_REQUIRED = ("title", "note", "source_lang", "target_lang", "lyrics", "demo_gloss")


@lru_cache(maxsize=1)
def load_sample() -> dict[str, str]:
    path = repo_root() / "shared" / "sample_lyrics.json"
    data = json.loads(path.read_text(encoding="utf-8"))
    missing = [key for key in _REQUIRED if not isinstance(data.get(key), str) or not data[key].strip()]
    if missing:
        raise RuntimeError(f"Sample lyrics file is missing: {', '.join(missing)}")
    return {key: data[key] for key in _REQUIRED}


def normalize_lyrics(text: str) -> str:
    lines = [line.strip() for line in text.replace("\r\n", "\n").replace("\r", "\n").split("\n")]
    return "\n".join(lines).strip()
