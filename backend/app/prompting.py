"""Few-shot continuation prompts for MzansiLM.

MzansiLM is a base decoder. It predicts the next tokens; it does not follow
chat instructions. These prompts repeat a short `source → target` pattern so
the model continues a gloss instead of being asked to role-play a translator.
The example lines are original phrases, not song lyrics.
"""

from __future__ import annotations

import os
import re
import unicodedata

from app.languages import Language

# Meaning-aligned phrases. A pair is used only when both languages have an
# entry and the two sides are not identical (isiZulu and siSwati often share
# a greeting, and copying that would teach the model to echo the input).
_EXAMPLES: tuple[dict[str, str], ...] = (
    {
        "afr": "Hallo",
        "eng": "Hello",
        "nbl": "Lotjhani",
        "nso": "Thobela",
        "sot": "Dumela",
        "ssw": "Sawubona",
        "tsn": "Dumela",
        "tso": "Xewani",
        "ven": "Ndaa",
        "xho": "Molo",
        "zul": "Sawubona",
    },
    {
        "afr": "Dankie",
        "eng": "Thank you",
        "nbl": "Ngiyathokoza",
        "nso": "Ke a leboga",
        "sot": "Kea leboha",
        "ssw": "Ngiyabonga",
        "tsn": "Ke a leboga",
        "tso": "Inkomu",
        "ven": "Ndo livhuwa",
        "xho": "Enkosi",
        "zul": "Ngiyabonga",
    },
    {
        "afr": "Ek dans",
        "eng": "I am dancing",
        "nso": "Ke a bina",
        "sot": "Kea bina",
        "ssw": "Ngiyadansa",
        "tsn": "Ke a bina",
        "xho": "Ndiyadanisa",
        "zul": "Ngiyadansa",
    },
)

_LANG_HEADER = re.compile(
    r"^(afrikaans|english|isindebele|sepedi|sesotho|siswati|setswana|"
    r"xitsonga|tshivenda|isixhosa|isizulu)\b",
    re.IGNORECASE,
)


def example_pairs(source: str, target: str) -> list[tuple[str, str]]:
    pairs: list[tuple[str, str]] = []
    for row in _EXAMPLES:
        if source not in row or target not in row:
            continue
        src_text = row[source]
        tgt_text = row[target]
        if src_text.casefold() == tgt_text.casefold():
            continue
        pairs.append((src_text, tgt_text))
    return pairs


def build_prompt(lyrics: str, source: Language, target: Language) -> str:
    blocks = [
        f"[{source.name} → {target.name}]\n{src_text} → {tgt_text}"
        for src_text, tgt_text in example_pairs(source.code, target.code)
    ]
    blocks.append(f"[{source.name} → {target.name}]\n{lyrics.strip()}\n→")
    return "\n\n".join(blocks)


def new_token_budget(lyrics: str) -> int:
    override = os.environ.get("BRAINS_MAX_NEW_TOKENS", "").strip()
    if override.isdigit():
        return max(8, min(int(override), 512))
    lines = max(1, sum(1 for line in lyrics.splitlines() if line.strip()))
    return max(32, min(24 * lines, 220))


def _is_block_header(line: str) -> bool:
    stripped = line.strip()
    if stripped.startswith("[") and "→" in stripped:
        return True
    match = _LANG_HEADER.match(stripped)
    if not match:
        return False
    rest = stripped[match.end() :].strip()
    return rest == "" or rest[:1] in "→:-"


def clean_continuation(raw: str, prompt: str) -> str:
    """Keep the gloss and drop a repeated prompt or a following example block.

    Output is NFC. The tokenizer normalizes to NFD, and exact string checks
    want the composed form.
    """
    text = unicodedata.normalize("NFC", raw or "")
    text = text.replace("\r\n", "\n").replace("\r", "\n")
    prompt_nfc = unicodedata.normalize("NFC", prompt or "")
    if prompt_nfc and text.startswith(prompt_nfc):
        text = text[len(prompt_nfc) :]
    elif prompt_nfc and prompt_nfc in text:
        text = text.split(prompt_nfc, 1)[1]
    text = text.strip()
    if text.startswith("→"):
        text = text[1:].strip()

    kept: list[str] = []
    for line in text.split("\n"):
        stripped = line.strip()
        if not stripped:
            # A blank line usually means the model has finished the gloss and
            # is about to invent another example.
            if kept:
                break
            continue
        if _is_block_header(stripped) or stripped == "→":
            break
        if stripped.startswith("→"):
            stripped = stripped[1:].strip()
        if stripped:
            kept.append(stripped)
    return "\n".join(kept).strip()
