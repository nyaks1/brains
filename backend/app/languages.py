"""South Africa's eleven official written languages, using the model card's codes.

The card's YAML tags are shorter (`af`, `zu`, `nr`, …). The prose on the card,
and Brains, use the codes below (`afr`, `zul`, `nbl`, …).
"""

from __future__ import annotations

from dataclasses import dataclass


@dataclass(frozen=True)
class Language:
    code: str
    name: str


LANGUAGES: tuple[Language, ...] = (
    Language("afr", "Afrikaans"),
    Language("eng", "English"),
    Language("nbl", "isiNdebele"),
    Language("nso", "Sepedi"),
    Language("sot", "Sesotho"),
    Language("ssw", "siSwati"),
    Language("tsn", "Setswana"),
    Language("tso", "Xitsonga"),
    Language("ven", "Tshivenda"),
    Language("xho", "isiXhosa"),
    Language("zul", "isiZulu"),
)

_BY_CODE = {lang.code: lang for lang in LANGUAGES}


def get_language(code: str) -> Language:
    try:
        return _BY_CODE[code]
    except KeyError as exc:
        known = ", ".join(lang.code for lang in LANGUAGES)
        raise KeyError(f"Unknown language '{code}'. Use one of: {known}") from exc
