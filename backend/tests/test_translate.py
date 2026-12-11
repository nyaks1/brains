"""API and prompt tests. They never call Hugging Face or load the model."""

from __future__ import annotations

import os
from pathlib import Path

import pytest
from fastapi.testclient import TestClient

from app.engine import aligned_rows
from app.languages import LANGUAGES, get_language
from app.prompting import build_prompt, clean_continuation
from app.sample_bank import load_sample

os.environ.pop("HF_TOKEN", None)
os.environ["BRAINS_INFERENCE_MODE"] = "auto"


@pytest.fixture()
def client(monkeypatch: pytest.MonkeyPatch) -> TestClient:
    monkeypatch.delenv("HF_TOKEN", raising=False)
    monkeypatch.setenv("BRAINS_INFERENCE_MODE", "auto")
    from app.main import app

    return TestClient(app)


def test_health_is_demo_without_a_token(client: TestClient) -> None:
    body = client.get("/api/health").json()
    assert body["ok"] is True
    assert body["mode"] == "stub"
    assert body["model"] == "uctnlp/mzansilm-125m"
    assert body["model_role"] == "base-decoder-lm"
    assert body["hf_token_configured"] is False
    assert "not a fine-tuned translator" in body["detail"]


def test_languages_match_the_model_card(client: TestClient) -> None:
    body = client.get("/api/languages").json()
    assert [item["code"] for item in body] == [lang.code for lang in LANGUAGES]
    assert body[0] == {"code": "afr", "name": "Afrikaans"}
    assert body[-1] == {"code": "zul", "name": "isiZulu"}


def test_sample_hides_the_hand_gloss(client: TestClient) -> None:
    body = client.get("/api/sample").json()
    assert "Sawubona, my friend" in body["lyrics"]
    assert "demo_gloss" not in body
    assert "not taken from a published song" in body["note"].lower()


def test_sample_verse_returns_the_hand_gloss(client: TestClient) -> None:
    sample = load_sample()
    response = client.post(
        "/api/translate",
        json={
            "lyrics": sample["lyrics"],
            "source_lang": "zul",
            "target_lang": "eng",
        },
    )
    assert response.status_code == 200
    body = response.json()
    assert body["mode"] == "stub"
    assert body["translation"] == sample["demo_gloss"]
    assert body["rows"][0] == {"source": "Sawubona, my friend", "gloss": "Hello, my friend"}
    assert len(body["rows"]) == 6
    assert "MzansiLM was not called" in body["disclaimer"]
    assert "base language model" in body["disclaimer"]


def test_other_lines_use_the_word_list_not_the_sample_gloss(client: TestClient) -> None:
    response = client.post(
        "/api/translate",
        json={"lyrics": "Sawubona gogo", "source_lang": "zul", "target_lang": "eng"},
    )
    body = response.json()
    assert response.status_code == 200
    assert body["translation"] == "Hello gogo"
    assert body["translation"] != load_sample()["demo_gloss"]
    assert "not a translation" in body["disclaimer"]


def test_demo_mode_refuses_to_invent_a_non_english_gloss(client: TestClient) -> None:
    response = client.post(
        "/api/translate",
        json={"lyrics": "Sawubona", "source_lang": "zul", "target_lang": "xho"},
    )
    body = response.json()
    assert body["mode"] == "stub"
    assert body["translation"] == "No demo gloss for this language pair."
    assert body["rows"] == []
    assert "Pick English" in body["disclaimer"]


def test_same_language_and_unknown_code(client: TestClient) -> None:
    same = client.post(
        "/api/translate",
        json={"lyrics": "Sawubona", "source_lang": "zul", "target_lang": "zul"},
    )
    assert same.status_code == 400
    assert "two different" in same.json()["detail"]
    unknown = client.post(
        "/api/translate",
        json={"lyrics": "Sawubona", "source_lang": "xxx", "target_lang": "eng"},
    )
    assert unknown.status_code == 400
    blank = client.post(
        "/api/translate",
        json={"lyrics": "   ", "source_lang": "zul", "target_lang": "eng"},
    )
    assert blank.status_code == 422


def test_auto_with_token_selects_huggingface_but_force_stub_wins(
    client: TestClient, monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.setenv("HF_TOKEN", "hf_test_token_not_real")
    monkeypatch.setenv("BRAINS_INFERENCE_MODE", "auto")
    health = client.get("/api/health").json()
    assert health["mode"] == "hf"
    assert health["hf_token_configured"] is True

    def fail_if_called(prompt: str, max_new_tokens: int) -> str:
        raise AssertionError("demo force should not call the model")

    monkeypatch.setattr("app.inference.hf_generate", fail_if_called)
    response = client.post(
        "/api/translate",
        json={
            "lyrics": "Sawubona",
            "source_lang": "zul",
            "target_lang": "eng",
            "force_mode": "stub",
        },
    )
    assert response.status_code == 200
    assert response.json()["mode"] == "stub"


def test_missing_token_on_forced_hf_does_not_pretend(client: TestClient) -> None:
    response = client.post(
        "/api/translate",
        json={
            "lyrics": "Sawubona",
            "source_lang": "zul",
            "target_lang": "eng",
            "force_mode": "hf",
        },
    )
    assert response.status_code == 400
    assert "HF_TOKEN" in response.json()["detail"]


def test_huggingface_continuation_is_cleaned(
    client: TestClient, monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.setenv("HF_TOKEN", "hf_test_token_not_real")
    monkeypatch.setenv("BRAINS_INFERENCE_MODE", "hf")

    def fake_generate(prompt: str, max_new_tokens: int) -> str:
        assert "Sawubona → Hello" in prompt
        assert "my heart is quiet" not in prompt
        return prompt + "\nI hear you\n\n[isiZulu → English]\nignored"

    monkeypatch.setattr("app.inference.hf_generate", fake_generate)
    response = client.post(
        "/api/translate",
        json={"lyrics": "Ngiyakuzwa", "source_lang": "zul", "target_lang": "eng"},
    )
    assert response.status_code == 200
    body = response.json()
    assert body["mode"] == "hf"
    assert body["translation"] == "I hear you"
    assert body["rows"] == [{"source": "Ngiyakuzwa", "gloss": "I hear you"}]
    assert "not a fine-tuned translation" in body["disclaimer"]
    assert "hf_test_token_not_real" not in response.text


def test_empty_model_continuation_is_an_error(
    client: TestClient, monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.setenv("HF_TOKEN", "hf_test_token_not_real")
    monkeypatch.setenv("BRAINS_INFERENCE_MODE", "hf")
    monkeypatch.setattr("app.inference.hf_generate", lambda prompt, max_new_tokens: " \n ")
    response = client.post(
        "/api/translate",
        json={"lyrics": "Ngiyakuzwa", "source_lang": "zul", "target_lang": "eng"},
    )
    assert response.status_code == 502
    assert "empty continuation" in response.json()["detail"]


def test_prompt_shape_and_cleaning() -> None:
    prompt = build_prompt("Ngiyakuzwa\nHamba nathi", get_language("zul"), get_language("eng"))
    assert "[isiZulu → English]" in prompt
    assert "Sawubona → Hello" in prompt
    assert "Ngiyabonga → Thank you" in prompt
    assert prompt.endswith("→")
    assert "Ngiyakuzwa\nHamba nathi" in prompt
    assert "my heart is quiet" not in prompt

    swati = build_prompt("Yebo", get_language("zul"), get_language("ssw"))
    assert "Sawubona → Sawubona" not in swati
    assert swati.endswith("→")

    xhosa = build_prompt("Sawubona", get_language("zul"), get_language("xho"))
    assert "Sawubona → Molo" in xhosa

    echoed = prompt + "\nYes\n\n[isiZulu → English]\nextra"
    assert clean_continuation(echoed, prompt) == "Yes"
    assert clean_continuation("The English line stays", "") == "The English line stays"
    assert clean_continuation("Hello\nEnglish → isiZulu\nMolo", "") == "Hello"
    assert clean_continuation("Cafe\u0301", "") == "Caf\u00e9"


def test_flutter_sources_match_the_fixture() -> None:
    sample = load_sample()
    root = Path(__file__).resolve().parents[2]
    sample_dart = (root / "client" / "lib" / "data" / "sample.dart").read_text(encoding="utf-8")
    languages_dart = (root / "client" / "lib" / "data" / "languages.dart").read_text(encoding="utf-8")
    assert sample["lyrics"] in sample_dart
    assert sample["note"] in sample_dart
    assert sample["title"] in sample_dart
    indexes = []
    for lang in LANGUAGES:
        assert f"'{lang.code}'" in languages_dart
        assert f"'{lang.name}'" in languages_dart
        indexes.append(languages_dart.index(f"'{lang.code}'"))
    assert indexes == sorted(indexes)


def test_aligned_rows_need_the_same_line_count() -> None:
    assert aligned_rows("a\nb", "one\ntwo") == [
        {"source": "a", "gloss": "one"},
        {"source": "b", "gloss": "two"},
    ]
    assert aligned_rows("a\nb", "only one") == []
