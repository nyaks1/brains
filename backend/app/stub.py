"""Demo gloss used when MzansiLM is not called.

The bundled verse has a human gloss. Anything else only swaps a tiny word
list into English, in the original word order. That is intentionally not a
translation.
"""

from __future__ import annotations

import re
from dataclasses import dataclass

from app.languages import Language
from app.sample_bank import load_sample, normalize_lyrics

# Tokens we are willing to swap in the demo. Not a dictionary.
_TO_ENGLISH = {
    "sawubona": "hello",
    "ngiyabonga": "thank you",
    "ngiyathokoza": "thank you",
    "ngiyakuthanda": "I love you",
    "ngiyakuzwa": "I hear you",
    "ngiyadansa": "I am dancing",
    "siyadansa": "we dance",
    "ebusuku": "at night",
    "kodwa": "but",
    "inhliziyo": "heart",
    "yami": "my",
    "ithulile": "is quiet",
    "ithule": "is quiet",
    "hamba": "go",
    "nathi": "with us",
    "umculo": "the music",
    "uyaphila": "is alive",
    "molo": "hello",
    "enkosi": "thank you",
    "dumela": "hello",
    "dankie": "thank you",
    "hallo": "hello",
    "thobela": "hello",
    "lotjhani": "hello",
    "xewani": "hello",
    "avuxeni": "good morning",
    "inkomu": "thank you",
    "ndaa": "hello",
    "yebo": "yes",
    "kea": "I",
}

_TOKEN = re.compile(r"\w+|[^\w\s]+|\s+", re.UNICODE)

_SAMPLE_DISCLAIMER = (
    "Demo gloss written by hand for the bundled sample. MzansiLM was not called. "
    "These lines are original demo text, not a published song, and the English is a human gloss. "
    "Set HF_TOKEN to ask the model for a continuation. MzansiLM is a base language model, "
    "not a fine-tuned translator, so that output will still be rough."
)

_LEXICON_DISCLAIMER = (
    "Demo gloss only. MzansiLM was not called. "
    "A tiny word list replaced a few familiar words and left everything else as written, "
    "in the original word order. This is not a translation. "
    "Set HF_TOKEN, or run local mode, to call MzansiLM. "
    "Even then it is a base language model that continues text, not a fine-tuned translator."
)

_OTHER_PAIR_DISCLAIMER = (
    "Demo mode only has a stand-in gloss into English. MzansiLM was not called. "
    "Pick English as the target to see the demo word list, or set HF_TOKEN to ask the model. "
    "MzansiLM is a base language model, not a fine-tuned translator."
)


@dataclass(frozen=True)
class StubGloss:
    translation: str
    disclaimer: str
    align: bool = True


def _match_case(token: str, replacement: str) -> str:
    if token.isupper():
        return replacement.upper()
    if token[:1].isupper():
        return replacement[:1].upper() + replacement[1:]
    return replacement


def _gloss_line(line: str) -> str:
    parts: list[str] = []
    for token in _TOKEN.findall(line):
        mapped = _TO_ENGLISH.get(token.casefold())
        parts.append(token if mapped is None else _match_case(token, mapped))
    return "".join(parts).strip()


def _lexicon_gloss(lyrics: str) -> str:
    glossed = [_gloss_line(line) if line.strip() else "" for line in lyrics.split("\n")]
    return "\n".join(glossed).strip()


def stub_gloss(lyrics: str, source: Language, target: Language) -> StubGloss:
    sample = load_sample()
    same_verse = normalize_lyrics(lyrics) == normalize_lyrics(sample["lyrics"])
    if same_verse and source.code == sample["source_lang"] and target.code == sample["target_lang"]:
        return StubGloss(translation=sample["demo_gloss"], disclaimer=_SAMPLE_DISCLAIMER)
    if target.code != "eng":
        return StubGloss(
            translation="No demo gloss for this language pair.",
            disclaimer=_OTHER_PAIR_DISCLAIMER,
            align=False,
        )
    return StubGloss(translation=_lexicon_gloss(lyrics), disclaimer=_LEXICON_DISCLAIMER)
