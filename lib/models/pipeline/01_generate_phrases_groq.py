"""Generate multi-style Vietnamese symptom phrases using Groq API.

Implements Spec Section 3.2:
  - Uses open-source models via Groq API (default: `qwen/qwen3.8-27b`,
    alternatives: `openai/gpt-oss-120b`, `openai/gpt-oss-20b`) with Pydantic
    Structured Outputs (`json_schema` with automatic `json_object` fallback).
  - Disables thinking overhead (`reasoning_effort="none"` on Qwen3/3.8) so
    generation is fast and never hits max-token truncation during JSON output.
  - Only expands natural-language expressions (does NOT generate medical knowledge).

Usage:
  $env:GROQ_API_KEY="gsk_..."
  python 01_generate_phrases_groq.py --list-models
  python 01_generate_phrases_groq.py --model qwen/qwen3.8-27b --limit 2 --overwrite
  python 01_generate_phrases_groq.py --model qwen/qwen3.8-27b --merge
"""

from __future__ import annotations

import argparse
import json
import os
import re
import sys
import time

from pydantic import BaseModel, Field

import config
from text_processing import normalize_text

PREFERRED_MODELS = [
    "qwen/qwen3.8-27b",
    "openai/gpt-oss-120b",
    "llama-3.3-70b-versatile",
    "meta-llama/llama-4-scout-17b-16e-instruct",
    "qwen/qwen3-32b",
    "openai/gpt-oss-20b",
    "llama-3.1-8b-instant",
]

_THINK_BLOCK_RE = re.compile(r"<think>.*?</think>", flags=re.DOTALL)
_CODE_FENCE_RE = re.compile(r"^```(?:json)?\s*|\s*```$", flags=re.IGNORECASE)


class GeneratedSymptomVariants(BaseModel):
    group1_short_panicked: list[str] = Field(
        description="Câu ngắn gọn, hoảng loạn, câu cụt (4-12 từ, tiếng Việt có dấu)."
    )
    group2_unaccented_slang: list[str] = Field(
        description="Câu KHÔNG DẤU tiếng Việt 100% (a-z), có thể kèm viết tắt ko/k/dc/cx."
    )
    group3_indirect_everyday: list[str] = Field(
        description="Câu mô tả gián tiếp đời thường của người đi rừng (không dùng thuật ngữ y khoa)."
    )
    group4_compound_negated: list[str] = Field(
        description="Câu ghép có liên từ (nhưng, mà, kèm, rồi) hoặc chứa phủ định tự nhiên."
    )


SYSTEM_PROMPT = """Bạn là chuyên gia tiếng Việt hỗ trợ mở rộng cách diễn đạt cho ứng dụng sơ cứu trekking.
QUY TẮC BẮT BUỘC:
1. Chỉ diễn đạt ĐÚNG triệu chứng/bối cảnh mục tiêu; KHÔNG tự bịa thêm triệu chứng khác (ví dụ nếu mục tiêu là nắng gắt thì không tự thêm ngất xỉu hay đau đầu).
2. Văn phong tự nhiên như người Việt nhắn tin khi đi rừng, ngắn gọn (4-14 từ), không trùng lặp giữa các nhóm.
3. Nhóm 2 phải KHÔNG DẤU hoàn toàn (chỉ ASCII tiếng Việt không dấu, viết tắt tự nhiên như ko, k, dc, cx).
4. Không bịa kiến thức y khoa hay chẩn đoán bệnh. Trả về đúng JSON schema."""


def build_user_prompt(symptom: dict, per_group: int = 6, group4_count: int = 4) -> str:
    syns = ", ".join(symptom["synonyms"][:6])
    return (
        f"Mục tiêu: {symptom['name']} (is_context={symptom['is_context']})\n"
        f"Từ đồng nghĩa: {syns}\n\n"
        f"Sinh đúng:\n"
        f"- group1_short_panicked: {per_group} câu ngắn, gấp gáp, có dấu.\n"
        f"- group2_unaccented_slang: {per_group} câu KHÔNG DẤU 100%, viết tắt tự nhiên.\n"
        f"- group3_indirect_everyday: {per_group} câu đời thường gián tiếp, không lặp câu cũ.\n"
        f"- group4_compound_negated: {group4_count} câu ghép hoặc có phủ định cục bộ ('... nhưng không ...', 'đã hết ...')."
    )


def fetch_available_models(client) -> list[str]:
    """Queries Groq `/models` endpoint for active text/chat models on this key."""
    resp = client.models.list()
    ids: list[str] = []
    for m in getattr(resp, "data", []):
        mid = getattr(m, "id", None)
        active = getattr(m, "active", True)
        if mid and active:
            ids.append(mid)
    return sorted(ids)


def is_text_chat_model(model_id: str) -> bool:
    lower = model_id.lower()
    excluded = ("whisper", "tts", "playai", "guard", "safeguard", "orpheus")
    return not any(x in lower for x in excluded)


def pick_best_available_model(available: list[str]) -> str | None:
    avail_set = set(available)
    for m in PREFERRED_MODELS:
        if m in avail_set:
            return m
    chat_models = [m for m in available if is_text_chat_model(m)]
    return chat_models[0] if chat_models else None


def _extract_json_payload(raw_text: str) -> str:
    text = _THINK_BLOCK_RE.sub("", raw_text).strip()
    text = _CODE_FENCE_RE.sub("", text).strip()
    start = text.find("{")
    end = text.rfind("}")
    if start != -1 and end > start:
        return text[start : end + 1]
    return text


def _reasoning_kwargs(model: str) -> dict:
    lower = model.lower()
    if "qwen3" in lower:
        # Instruct / non-thinking mode avoids wasting tokens on <think> blocks
        return {"reasoning_effort": "none"}
    if "gpt-oss" in lower:
        return {"reasoning_effort": "low"}
    return {}


def call_groq_structured(
    client,
    model: str,
    symptom: dict,
    per_group: int = 6,
    group4_count: int = 4,
) -> GeneratedSymptomVariants:
    from groq import AuthenticationError, BadRequestError, NotFoundError

    schema = GeneratedSymptomVariants.model_json_schema()
    user_prompt = build_user_prompt(symptom, per_group=per_group, group4_count=group4_count)
    extra_kwargs = _reasoning_kwargs(model)

    def _invoke(use_schema: bool, use_extra: bool):
        kwargs = dict(extra_kwargs) if use_extra else {}
        if use_schema:
            return client.chat.completions.create(
                model=model,
                messages=[
                    {"role": "system", "content": SYSTEM_PROMPT},
                    {"role": "user", "content": user_prompt},
                ],
                temperature=0.6,
                max_tokens=4096,
                response_format={
                    "type": "json_schema",
                    "json_schema": {
                        "name": "symptom_variants",
                        "strict": True,
                        "schema": schema,
                    },
                },
                **kwargs,
            )
        return client.chat.completions.create(
            model=model,
            messages=[
                {
                    "role": "system",
                    "content": SYSTEM_PROMPT
                    + "\nSchema JSON:\n"
                    + json.dumps(schema, ensure_ascii=False),
                },
                {"role": "user", "content": user_prompt},
            ],
            temperature=0.6,
            max_tokens=4096,
            response_format={"type": "json_object"},
            **kwargs,
        )

    try:
        resp = _invoke(use_schema=True, use_extra=True)
    except (NotFoundError, AuthenticationError):
        raise
    except BadRequestError as err:
        err_msg = str(err).lower()
        # Drop reasoning_effort if model rejects parameter, or fall back to json_object
        if "reasoning_effort" in err_msg:
            try:
                resp = _invoke(use_schema=True, use_extra=False)
            except BadRequestError:
                resp = _invoke(use_schema=False, use_extra=False)
        else:
            try:
                resp = _invoke(use_schema=False, use_extra=True)
            except BadRequestError:
                resp = _invoke(use_schema=False, use_extra=False)

    content = _extract_json_payload(resp.choices[0].message.content or "")
    return GeneratedSymptomVariants.model_validate_json(content)


def main() -> int:
    parser = argparse.ArgumentParser(description="Generate symptom phrase variants with Groq API")
    parser.add_argument("--model", default="qwen/qwen3.8-27b", help="Groq model ID")
    parser.add_argument(
        "--auto-model",
        action="store_true",
        help="Automatically pick the best active Llama/Qwen model available on your Groq key",
    )
    parser.add_argument(
        "--list-models",
        action="store_true",
        help="List all active Groq models accessible with your GROQ_API_KEY and exit",
    )
    parser.add_argument("--symptom-id", default=None, help="Only process one symptom ID")
    parser.add_argument("--limit", type=int, default=None, help="Limit number of symptoms")
    parser.add_argument("--per-group", type=int, default=6, help="Phrases per group (Groups 1-3)")
    parser.add_argument("--group4-count", type=int, default=4, help="Compound/negated phrases (Group 4)")
    parser.add_argument("--delay", type=float, default=0.4, help="Delay between requests (seconds)")
    parser.add_argument("--overwrite", action="store_true", help="Regenerate even if cached in groq_generated_raw.json")
    parser.add_argument("--merge", action="store_true", help="Merge groups 1-3 into symptoms.json")
    parser.add_argument("--dry-run", action="store_true", help="Print prompt without calling Groq API")
    args = parser.parse_args()

    symptoms = json.loads(config.SYMPTOMS_PATH.read_text(encoding="utf-8"))
    if args.symptom_id:
        symptoms_target = [s for s in symptoms if s["id"] == args.symptom_id]
        if not symptoms_target:
            print(f"[ERROR] Symptom ID '{args.symptom_id}' not found.", file=sys.stderr)
            return 1
    else:
        symptoms_target = symptoms[: args.limit] if args.limit else symptoms

    if args.dry_run:
        sample = symptoms_target[0]
        print("=== DRY RUN SYSTEM PROMPT ===")
        print(SYSTEM_PROMPT)
        print("\n=== DRY RUN USER PROMPT ===")
        print(build_user_prompt(sample, per_group=args.per_group, group4_count=args.group4_count))
        print("\n=== TARGET JSON SCHEMA ===")
        print(json.dumps(GeneratedSymptomVariants.model_json_schema(), ensure_ascii=False, indent=2))
        return 0

    api_key = os.environ.get("GROQ_API_KEY")
    if not api_key:
        print("[ERROR] GROQ_API_KEY environment variable is not set.", file=sys.stderr)
        return 1

    from groq import AuthenticationError, Groq, NotFoundError

    client = Groq(api_key=api_key)

    try:
        available_models = fetch_available_models(client)
    except Exception as exc:
        print(f"[ERROR] Could not query Groq models list: {exc}", file=sys.stderr)
        return 1

    if args.list_models:
        print("=== AVAILABLE GROQ MODELS ON YOUR API KEY ===")
        for mid in available_models:
            tag = " [chat]" if is_text_chat_model(mid) else " [other]"
            print(f"  - {mid}{tag}")
        suggested = pick_best_available_model(available_models)
        if suggested:
            print(f"\nSuggested command:\n  python 01_generate_phrases_groq.py --model {suggested} --merge")
        return 0

    selected_model = args.model
    if selected_model not in available_models:
        if args.auto_model:
            fallback = pick_best_available_model(available_models)
            if not fallback:
                print("[ERROR] No usable text/chat models found on your Groq API key.", file=sys.stderr)
                return 1
            print(f"[INFO] Model '{selected_model}' unavailable; auto-selected '{fallback}'.")
            selected_model = fallback
        else:
            chat_models = [m for m in available_models if is_text_chat_model(m)]
            print(
                f"[ERROR] Model '{selected_model}' is not available on your Groq API key.\n"
                f"Active chat models on your key:\n  " + "\n  ".join(chat_models),
                file=sys.stderr,
            )
            return 1

    print(f"Using Groq model: {selected_model} (per_group={args.per_group}, group4={args.group4_count})")

    raw_out_path = config.DATA_DIR / "groq_generated_raw.json"
    compound_out_path = config.DATA_DIR / "generated_compound_negated.jsonl"

    existing_raw: dict[str, dict] = {}
    if raw_out_path.exists():
        existing_raw = json.loads(raw_out_path.read_text(encoding="utf-8"))

    for idx, sym in enumerate(symptoms_target, start=1):
        sid = sym["id"]
        if sid in existing_raw and not args.overwrite:
            print(f"[{idx}/{len(symptoms_target)}] {sid}: using cached result.")
            continue

        t0 = time.perf_counter()
        print(f"[{idx}/{len(symptoms_target)}] Generating for {sid} ({sym['name']})...", end=" ", flush=True)
        for attempt in range(3):
            try:
                parsed = call_groq_structured(
                    client,
                    selected_model,
                    sym,
                    per_group=args.per_group,
                    group4_count=args.group4_count,
                )
                existing_raw[sid] = parsed.model_dump()
                dt = time.perf_counter() - t0
                print(f"OK ({dt:.1f}s)")
                break
            except (NotFoundError, AuthenticationError) as exc:
                print(f"\n[FATAL] {exc}", file=sys.stderr)
                return 1
            except Exception as exc:
                wait_s = max(args.delay, 1.0) * (2**attempt)
                print(f"\n  Attempt {attempt + 1} failed: {exc}. Retrying in {wait_s:.1f}s...")
                time.sleep(wait_s)
        else:
            print(f"  [WARN] Skipped {sid} after 3 failed attempts.")
            continue

        raw_out_path.write_text(
            json.dumps(existing_raw, ensure_ascii=False, indent=2),
            encoding="utf-8",
        )
        time.sleep(args.delay)

    compound_records: list[dict] = []
    for sid, payload in existing_raw.items():
        for text in payload.get("group4_compound_negated", []):
            compound_records.append(
                {
                    "text": text.strip(),
                    "seed_symptom_id": sid,
                    "needs_manual_label_review": True,
                }
            )

    with compound_out_path.open("w", encoding="utf-8") as f:
        for rec in compound_records:
            f.write(json.dumps(rec, ensure_ascii=False) + "\n")
    print(f"Saved {len(compound_records)} Group 4 compound/negated candidates to {compound_out_path}")

    if args.merge:
        by_id = {s["id"]: s for s in symptoms}
        merged_count = 0
        for sid, payload in existing_raw.items():
            if sid not in by_id:
                continue
            existing_phrases = list(by_id[sid]["phrases"])
            seen = {normalize_text(p, expand_abbrev=False) for p in existing_phrases}
            candidates = (
                payload.get("group1_short_panicked", [])
                + payload.get("group2_unaccented_slang", [])
                + payload.get("group3_indirect_everyday", [])
            )
            for p in candidates:
                cleaned = p.strip()
                norm = normalize_text(cleaned, expand_abbrev=False)
                if cleaned and norm not in seen:
                    seen.add(norm)
                    existing_phrases.append(cleaned)
                    merged_count += 1
            by_id[sid]["phrases"] = existing_phrases

        config.SYMPTOMS_PATH.write_text(
            json.dumps(symptoms, ensure_ascii=False, indent=2),
            encoding="utf-8",
        )
        print(
            f"Merged {merged_count} new variants into {config.SYMPTOMS_PATH}. "
            "Run 02_clean_and_validate_data.py next to deduplicate and export review sheet!"
        )

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
