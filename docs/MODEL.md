# MzansiLM in Brains

Brains glosses song lyrics with [uctnlp/mzansilm-125m](https://huggingface.co/uctnlp/mzansilm-125m). That model is a **base pretrained decoder-only language model**. It is not an instruction-tuned translator, and Brains does not pretend otherwise.

## What the checkpoint actually is

MzansiLM 125M was pretrained from scratch by the UCT NLP group on [MzansiText](https://huggingface.co/datasets/uctnlp/mzansi-text), an open corpus of South Africa's eleven official written languages. It was published at LREC 2026 ([paper](https://aclanthology.org/2026.lrec-1.109/), [arXiv:2603.20732](https://arxiv.org/abs/2603.20732)). The license is Apache 2.0.

Out of the box it continues text. A prompt like "translate this verse into English" is not a task it was trained to follow. Classification, translation, and chat all need a fine-tune first. The model card says this directly.

Rough shape of the network, so the size is obvious:

| | |
| --- | --- |
| Parameters | 125,008,384 |
| Family | Llama-style decoder, grouped-query attention |
| Layers / hidden / intermediate | 30 / 512 / 1536 |
| Heads | 9 query, 3 key-value, `head_dim` 56 |
| Context | 2048 tokens |
| Vocab | 65,536 byte-level BPE, trained on MzansiText |

Pretraining text is uneven. Afrikaans, English, isiZulu, isiXhosa, and Sesotho have the most of it. Setswana, Sepedi, Xitsonga, siSwati, Tshivenda, and isiNdebele have much less, so continuations in those languages will be weaker even after a careful prompt.

125 million parameters is small enough to run on a CPU. It is not big enough to be a general translator. Treat every gloss as a rough reading aid.

## What Brains does today

The API in `backend/app` has three modes, picked by `BRAINS_INFERENCE_MODE`:

| Mode | Behaviour |
| --- | --- |
| `auto` (default) | Hugging Face Inference when `HF_TOKEN` is set, otherwise the demo gloss |
| `stub` | Demo gloss only. The model is never called |
| `hf` | Hugging Face Inference. Fails clearly if the token or the route is missing |
| `local` | Loads the checkpoint with transformers and generates on this machine |

The demo gloss is not the model. For the bundled verse it is a human gloss shipped in `shared/sample_lyrics.json`. For any other line into English it swaps a handful of common words and leaves the rest, in the original word order. Other language pairs get an explicit "no demo gloss" message. The JSON field `disclaimer` always says whether MzansiLM ran.

When the model does run, Brains does **not** use a chat template. It builds a few-shot continuation that looks like parallel lines:

```text
[isiZulu → English]
Sawubona → Hello

[isiZulu → English]
Ngiyabonga → Thank you

[isiZulu → English]
<the pasted lyrics>
→
```

The example lines are short original phrases in `backend/app/prompting.py`, not lyrics from released songs. Identical pairs are skipped, so isiZulu → siSwati does not get `Sawubona → Sawubona`. Generation is greedy, capped (about 24 new tokens per line, at most 220), and the API keeps the text after the last arrow. It stops if the model starts another `[Language → Language]` block or a blank line, which is where a base model usually wanders off. The UI shows that text beside the original and repeats that it is not a fine-tuned translation.

This will often be wrong, partial, or just a continuation of the lyric. That is the checkpoint, not a broken button. The useful next step is fine-tuning, below.

## Tokenizer and transformers traps

Three details from the model card will bite a normal `generate` call:

1. **Trailing EOS.** The tokenizer wraps one input as `[BOS] text [EOS]`. If you leave the EOS token in the input, generation stops immediately. `backend/app/inference.py` drops that last token before `model.generate` in local mode. Hosted inference does its own tokenization, so Brains cannot strip it there. An empty hosted continuation is returned as an error that says so, not as a blank success.

2. **NFD in, NFC out.** The tokenizer normalizes to NFD (decomposed accents). Brains normalizes decoded text back to NFC before showing it or comparing strings.

3. **Pin transformers.** The checkpoint sets `head_dim=56` with `hidden_size=512` and 9 attention heads. Transformers 5's Llama config currently rejects that, even with `head_dim` set. Install:

   ```bash
   pip install -r backend/requirements-local.txt
   ```

   which pins `transformers>=4.52.4,<5`. On Transformers 5, register compatibility from [Anri-Lombard/sallm](https://github.com/Anri-Lombard/sallm) before loading:

   ```python
   from sallm.models.llama_compatibility import register_llama_compatibility

   register_llama_compatibility()
   ```

   Brains does not depend on `sallm`. The pin is the path this repo tests against.

Local load, matching the card plus the EOS strip:

```python
import torch
from transformers import AutoModelForCausalLM, AutoTokenizer

model_id = "uctnlp/mzansilm-125m"
tokenizer = AutoTokenizer.from_pretrained(model_id)
model = AutoModelForCausalLM.from_pretrained(model_id)
model.eval()

prompt = "Namuhla sifunda ngolimi ngoba abantu"
inputs = tokenizer(prompt, return_tensors="pt")
if inputs["input_ids"][0, -1].item() == tokenizer.eos_token_id:
    inputs = {key: value[:, :-1] for key, value in inputs.items()}

with torch.no_grad():
    output = model.generate(
        **inputs,
        max_new_tokens=50,
        eos_token_id=tokenizer.eos_token_id,
        pad_token_id=tokenizer.pad_token_id,
    )
print(tokenizer.decode(output[0], skip_special_tokens=True))
```

Run that path from the API with `BRAINS_INFERENCE_MODE=local`. The first request downloads the weights (public, a few hundred megabytes). Keep uvicorn on one worker so the process does not load the model twice. CPU is enough. A CUDA or Apple MPS device is used when PyTorch can see it. Weights stay in the checkpoint dtype.

Hosted calls use `huggingface_hub.InferenceClient` against provider `hf-inference` unless `HF_PROVIDER` or `HF_BASE_URL` is set. `HF_BASE_URL` is the escape hatch for a dedicated Inference Endpoint. The model is tagged `endpoints_compatible` and `text-generation`. A public serverless route can still be missing or cold; the API surfaces that, and the app can fall back to the demo gloss on purpose.

## Language codes

Brains uses the codes from the model card's prose, not the shorter YAML tags:

| Brains | Card YAML tag | Name in the UI |
| --- | --- | --- |
| `afr` | `af` | Afrikaans |
| `eng` | `en` | English |
| `nbl` | `nr` | isiNdebele |
| `nso` | `nso` | Sepedi |
| `sot` | `st` | Sesotho |
| `ssw` | `ss` | siSwati |
| `tsn` | `tn` | Setswana |
| `tso` | `ts` | Xitsonga |
| `ven` | `ve` | Tshivenda |
| `xho` | `xh` | isiXhosa |
| `zul` | `zu` | isiZulu |

## Fine-tune it for translation

Apache 2.0 allows training on this checkpoint and shipping the result. Keep the UCT NLP credit and the license notice with any weights you redistribute.

A prompt-only wrapper will not become a translator. Fine-tune the same continuation format the app already sends, so production and training match.

1. **Data.** Start with public South African bitext (Autshumato, OPUS, and similar) if the license of each set allows training. That teaches news-style sentences, not Amapiano. Code-switching, slang, vocables, and half-English lines will not be in that data. Add a small set of lyric lines you gloss by hand, and keep a dev slice you never train on. Do not paste copyrighted lyrics into a training set you plan to publish.

2. **Format.** One training string per pair, completion after the arrow:

   ```text
   [isiZulu → English]
   Sawubona → Hello

   [isiZulu → English]
   <source line or short verse>
   →
   <target gloss>
   ```

   Mask the loss on the prompt and learn the completion (TRL's completion-only collator, or a labels mask of `-100` on the prompt tokens). Training the model to copy the whole prompt is wasted steps.

3. **Fit.** 125M is a full fine-tune on one consumer GPU, and a LoRA (`r` 16 is a reasonable start) is enough to iterate. Stay on `transformers>=4.52.4,<5` for the reasons above. The training code released with the paper lives in [Anri-Lombard/sallm](https://github.com/Anri-Lombard/sallm); Hugging Face `Trainer` is enough if you would rather not adopt that repo.

4. **Eval.** chrF on held-out bitext is a smoke test. It will not tell you if a gloss of a song is useful or misleading. Score 50 lyric lines you did not train on as useful, misleading, or nonsense. Do not describe the model as production translation from an automatic metric.

5. **Ship it back.** Point `HF_MODEL_ID` at the fine-tuned repo. Keep the same prompt markers. If you switch to a chat template later, change `build_prompt` and the UI copy together. Until a human check looks decent, leave the disclaimer on the result screen.

## Citation

```bibtex
@inproceedings{lombard-etal-2026-mzansitext,
    title = "{M}zansi{T}ext and {M}zansi{LM}: An Open Corpus and Decoder-Only Language Model for {S}outh {A}frican Languages",
    author = "Lombard, Anri M.  and
      Mawere, Simbarashe  and
      Aina, Temi  and
      Wolff, Ethan  and
      Gumede, Sbonelo  and
      Novick, Elan  and
      Meyer, Francois  and
      Buys, Jan",
    booktitle = "Proceedings of the Fifteenth Language Resources and Evaluation Conference",
    year = "2026",
    publisher = "ELRA Language Resource Association",
    url = "https://aclanthology.org/2026.lrec-1.109/",
    doi = "10.63317/4g7i3kqszquh",
    pages = "1394--1408"
}
```
