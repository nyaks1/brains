# Brains

Brains is a lyrics helper for Amapiano and other South African songs. Paste a verse, pick a source language and a target language, and read a gloss beside the original.

Nyakallo Masiu is building it for himself first, so a song can be followed all the way through. The app is a personal tool. It does not stream music, it is not a store release, and it does not claim production translation quality.

The model is [MzansiLM 125M](https://huggingface.co/uctnlp/mzansilm-125m) from UCT NLP, Apache 2.0. It is a **base pretrained language model**. It continues text. It was not instruction-tuned to translate. Read [docs/MODEL.md](docs/MODEL.md) before treating a gloss as something you can trust. With no Hugging Face token, the API returns a **demo gloss** and the screen says the model was not called.

Web is the first target. The same Flutter project includes Android, iOS, and desktop folders for later.

## Run it

You need Python 3.11+ and the Flutter stable channel (this repo was created with Flutter 3.50). On Ubuntu, install `python3-venv` first if `python3 -m venv` says ensurepip is missing.

**API** — from the repo root:

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate          # Windows: .venv\Scripts\activate
pip install -r requirements.txt
uvicorn app.main:app --reload --port 8000
```

Open [http://127.0.0.1:8000/api/health](http://127.0.0.1:8000/api/health). `mode` should be `stub` until you set a token. Interactive docs are at [http://127.0.0.1:8000/docs](http://127.0.0.1:8000/docs).

**App** — in another terminal, from the repo root:

```bash
cd client
flutter pub get
flutter run -d chrome --dart-define=API_BASE=http://127.0.0.1:8000
```

`flutter run -d web-server` is the same UI without opening a browser window. On a locked-down Linux desktop, Chrome sometimes needs:

```bash
flutter run -d chrome --web-browser-flag=--no-sandbox --dart-define=API_BASE=http://127.0.0.1:8000
```

Tap **Try sample lyrics**, then **Translate**. The sample is an original demo verse in `shared/sample_lyrics.json`, not a released song. In demo mode the English beside it is a human gloss written for that verse.

CORS on the API allows any origin so Flutter web on a random localhost port can call it. That is a local-dev default, not a production config.

## Environment

Copy `.env.example` to `.env` in the repo root, or export the variables. A value already in the shell wins over `.env`.

| Variable | Default | Role |
| --- | --- | --- |
| `BRAINS_INFERENCE_MODE` | `auto` | `auto`, `stub`, `hf`, or `local` |
| `HF_TOKEN` | empty | Hugging Face read token. `auto` calls the model only when this is set |
| `HF_MODEL_ID` | `uctnlp/mzansilm-125m` | Hub repo, or a fine-tune later |
| `HF_PROVIDER` | `hf-inference` | Passed to `InferenceClient` |
| `HF_BASE_URL` | empty | Dedicated Inference Endpoint, if you have one |
| `BRAINS_MAX_NEW_TOKENS` | scaled to the verse | Cap, 8–512 |

`auto` with no token is the demo gloss. `hf` with no token is an error, not a silent fake translation. The result screen has **Show a demo gloss instead** when a model call fails.

## Local model

125M fits on a CPU. Install the extra stack (this is the transformers pin from the model card) and switch modes:

```bash
pip install -r backend/requirements-local.txt
BRAINS_INFERENCE_MODE=local uvicorn app.main:app --port 8000
```

Use one worker. The process keeps the weights in memory after the first request. Details, including the trailing-EOS trap and why Transformers 5 will not load this checkpoint, are in [docs/MODEL.md](docs/MODEL.md).

## Tests

```bash
cd backend
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements-dev.txt
pytest

cd ../client
flutter test
```

The Python tests never download weights and never call Hugging Face.

## Layout

```text
backend/          FastAPI app. Prompt, demo gloss, HF client, local generate
client/           Flutter app (web, Android, iOS, desktop)
docs/MODEL.md     What MzansiLM is, and how to fine-tune it for translation
shared/           Demo verse shared by the API and checked against the app
```

Languages in the pickers: Afrikaans, English, isiNdebele, Sepedi, Sesotho, siSwati, Setswana, Xitsonga, Tshivenda, isiXhosa, isiZulu. Codes are `afr`, `eng`, `nbl`, `nso`, `sot`, `ssw`, `tsn`, `tso`, `ven`, `xho`, `zul`.

## Later

Mobile and desktop builds use the same `client/` project (`flutter build apk`, `flutter build ios`, `flutter build macos`, `flutter build linux`, `flutter build windows`) once those SDKs are installed. Point `API_BASE` at wherever the API runs.

A real translator means fine-tuning MzansiLM on the same `source → target` pattern the API already sends. The steps are in [docs/MODEL.md](docs/MODEL.md). Until that exists, the disclaimer stays.

## Credit

MzansiLM and MzansiText are by the UCT NLP group (Lombard et al., LREC 2026), Apache 2.0. Brains’s own code is Apache 2.0. See `LICENSE`.
