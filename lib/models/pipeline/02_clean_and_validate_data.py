"""Validate medical schemas, deduplicate semantic near-duplicates (cosine > 0.90),
check anti-leakage against test_text.jsonl, and export manual review sheet.

Usage:
  python 02_clean_and_validate_data.py
  python 02_clean_and_validate_data.py --dedup --apply
  python 02_clean_and_validate_data.py --dedup --use-embeddings --apply
"""

from __future__ import annotations

import argparse
import csv
import json
import sys
from collections import Counter
from pathlib import Path

import numpy as np
from sklearn.feature_extraction.text import TfidfVectorizer

import config
from text_processing import clean_for_matching, normalize_text, strip_vietnamese_diacritics


def validate_schemas() -> tuple[list[dict], list[dict], list[dict], list[dict]]:
    diseases = json.loads(config.DISEASES_PATH.read_text(encoding="utf-8"))
    symptoms = json.loads(config.SYMPTOMS_PATH.read_text(encoding="utf-8"))
    first_aid = json.loads(config.FIRST_AID_PATH.read_text(encoding="utf-8"))

    disease_ids = [d["id"] for d in diseases]
    symptom_ids = [s["id"] for s in symptoms]
    assert len(disease_ids) == len(set(disease_ids)), "Duplicate disease IDs found!"
    assert len(symptom_ids) == len(set(symptom_ids)), "Duplicate symptom IDs found!"

    disease_id_set = set(disease_ids)
    symptom_id_set = set(symptom_ids)

    errors: list[str] = []

    if not (30 <= len(diseases) <= 40):
        errors.append(f"Disease count {len(diseases)} outside spec range [30, 40].")
    if not (60 <= len(symptoms) <= 100):
        errors.append(f"Symptom count {len(symptoms)} outside spec range [60, 100].")

    for d in diseases:
        for ctx in d.get("required_contexts", []):
            if ctx not in symptom_id_set:
                errors.append(f"Disease {d['id']} references unknown context '{ctx}'.")
            else:
                ctx_obj = next(s for s in symptoms if s["id"] == ctx)
                if not ctx_obj["is_context"]:
                    errors.append(f"Disease {d['id']} context '{ctx}' has is_context=false.")

    phrase_counts = []
    for s in symptoms:
        cnt = len(s.get("phrases", []))
        phrase_counts.append(cnt)
        if cnt < 25:
            errors.append(f"Symptom {s['id']} has only {cnt} phrases (spec recommends 25-40).")

    fa_ids = {item["disease_id"] for item in first_aid}
    missing_fa = disease_id_set - fa_ids
    extra_fa = fa_ids - disease_id_set
    if missing_fa:
        errors.append(f"Missing first_aid entries for: {sorted(missing_fa)}")
    if extra_fa:
        errors.append(f"Extra unknown first_aid entries: {sorted(extra_fa)}")

    for item in first_aid:
        d = next((x for x in diseases if x["id"] == item["disease_id"]), None)
        if d and d["is_dangerous"] and not item.get("emergency_note", "").strip():
            errors.append(f"Dangerous disease '{d['id']}' missing emergency_note!")
        for req_list in ("steps", "do_not", "when_to_evacuate", "sources"):
            if not item.get(req_list):
                errors.append(f"first_aid '{item['disease_id']}' empty '{req_list}'.")

    # Matrix validation
    matrix_rows: list[dict] = []
    disease_matrix_counts: Counter[str] = Counter()
    with config.MATRIX_PATH.open("r", encoding="utf-8", newline="") as f:
        for row in csv.DictReader(f):
            matrix_rows.append(row)
            d_id = row["disease_id"].strip()
            s_id = row["symptom_id"].strip()
            freq = row["frequency_level"].strip()
            if d_id not in disease_id_set:
                errors.append(f"matrix.csv unknown disease_id '{d_id}'.")
            if s_id not in symptom_id_set:
                errors.append(f"matrix.csv unknown symptom_id '{s_id}'.")
            if freq not in config.FREQUENCY_WEIGHTS:
                errors.append(f"matrix.csv invalid frequency_level '{freq}'.")
            disease_matrix_counts[d_id] += 1

    for d_id in disease_ids:
        if disease_matrix_counts[d_id] < 2:
            errors.append(f"Disease '{d_id}' has < 2 matrix entries ({disease_matrix_counts[d_id]}).")

    # JSONL evaluation file validation
    for label, path in [("dev_text", config.DEV_TEXT_PATH), ("test_text", config.TEST_TEXT_PATH)]:
        lines = [ln.strip() for ln in path.read_text(encoding="utf-8").splitlines() if ln.strip()]
        for i, ln in enumerate(lines, 1):
            rec = json.loads(ln)
            for lbl in rec.get("labels", []):
                if lbl["id"] not in symptom_id_set:
                    errors.append(f"{label}:{i} unknown symptom id '{lbl['id']}'.")

    rank_lines = [ln.strip() for ln in config.TEST_RANK_PATH.read_text(encoding="utf-8").splitlines() if ln.strip()]
    rank_counts: Counter[str] = Counter()
    for i, ln in enumerate(rank_lines, 1):
        rec = json.loads(ln)
        tgt = rec["target_disease_id"]
        if tgt not in disease_id_set:
            errors.append(f"test_rank:{i} unknown disease '{tgt}'.")
        rank_counts[tgt] += 1
        for sid in rec.get("present_ids", []) + rec.get("negated_ids", []):
            if sid not in symptom_id_set:
                errors.append(f"test_rank:{i} unknown symptom '{sid}'.")

    for d_id in disease_ids:
        if rank_counts[d_id] < 5:
            errors.append(f"test_rank.jsonl has only {rank_counts[d_id]} cases for '{d_id}' (spec: 5-10).")

    print("=== DATASET SUMMARY ===")
    print(f"Diseases: {len(diseases)} (dangerous: {sum(1 for d in diseases if d['is_dangerous'])})")
    print(f"Symptoms: {len(symptoms)} (contexts: {sum(1 for s in symptoms if s['is_context'])})")
    print(f"Phrases per symptom: min={min(phrase_counts)}, max={max(phrase_counts)}, total={sum(phrase_counts)}")
    print(f"Matrix edges: {len(matrix_rows)}")
    print(f"First-aid guides: {len(first_aid)}")
    print(f"dev_text: {sum(1 for l in config.DEV_TEXT_PATH.read_text(encoding='utf-8').splitlines() if l.strip())}")
    print(f"test_text: {sum(1 for l in config.TEST_TEXT_PATH.read_text(encoding='utf-8').splitlines() if l.strip())}")
    print(f"test_rank: {len(rank_lines)} (min/disease={min(rank_counts.values())}, max/disease={max(rank_counts.values())})")

    if errors:
        print("\n[VALIDATION ERRORS]")
        for e in errors:
            print(f"  - {e}")
        raise SystemExit(1)
    print("\n[OK] All schemas and integrity constraints passed!")
    return diseases, symptoms, first_aid, matrix_rows


def deduplicate_phrases(
    symptoms: list[dict],
    threshold: float = 0.90,
    use_embeddings: bool = False,
) -> tuple[list[dict], int]:
    """Removes semantically near-duplicate phrases (cosine > 0.90) per symptom."""
    encoder = None
    if use_embeddings:
        from sentence_transformers import SentenceTransformer

        encoder = SentenceTransformer(config.E5_MODEL_ID)

    removed_total = 0
    for sym in symptoms:
        phrases = sym["phrases"]
        if len(phrases) <= 1:
            continue

        # Exact normalized dedup first
        unique_phrases: list[str] = []
        seen_norm: set[str] = set()
        for p in phrases:
            n = clean_for_matching(normalize_text(p, expand_abbrev=False))
            if n and n not in seen_norm:
                seen_norm.add(n)
                unique_phrases.append(p.strip())

        if len(unique_phrases) <= 1:
            removed_total += len(phrases) - len(unique_phrases)
            sym["phrases"] = unique_phrases
            continue

        if encoder is not None:
            embs = encoder.encode(
                [f"passage: {normalize_text(p, False)}" for p in unique_phrases],
                normalize_embeddings=True,
                show_progress_bar=False,
            )
            sim_mat = embs @ embs.T
        else:
            vec = TfidfVectorizer(analyzer="char_wb", ngram_range=(3, 5), norm="l2")
            x = vec.fit_transform([clean_for_matching(normalize_text(p, False)) for p in unique_phrases])
            sim_mat = (x @ x.T).toarray()

        kept_indices: list[int] = []
        for i in range(len(unique_phrases)):
            is_dup = False
            for j in kept_indices:
                if float(sim_mat[i, j]) > threshold:
                    is_dup = True
                    break
            if not is_dup:
                kept_indices.append(i)

        deduped = [unique_phrases[i] for i in kept_indices]
        removed_total += len(phrases) - len(deduped)
        sym["phrases"] = deduped

    return symptoms, removed_total


def check_data_leakage(symptoms: list[dict]) -> None:
    """Checks for exact or near-exact leakage between symptoms.phrases and test_text."""
    train_norm_to_sid: dict[str, str] = {}
    train_corpus: list[str] = []
    train_sids: list[str] = []
    for sym in symptoms:
        for p in sym["phrases"]:
            n = clean_for_matching(normalize_text(p, expand_abbrev=True))
            if n:
                train_norm_to_sid[n] = sym["id"]
                train_corpus.append(n)
                train_sids.append(sym["id"])

    test_lines = [
        json.loads(ln)["text"]
        for ln in config.TEST_TEXT_PATH.read_text(encoding="utf-8").splitlines()
        if ln.strip()
    ]
    test_norms = [clean_for_matching(normalize_text(t, expand_abbrev=True)) for t in test_lines]

    exact_leaks = [t for t in test_norms if t in train_norm_to_sid]

    vec = TfidfVectorizer(analyzer="char_wb", ngram_range=(3, 5), norm="l2")
    x_train = vec.fit_transform(train_corpus)
    x_test = vec.transform(test_norms)
    sims = (x_test @ x_train.T).toarray()
    near_leaks: list[tuple[str, str, float]] = []
    for i, row in enumerate(sims):
        j = int(np.argmax(row))
        if float(row[j]) > 0.92:
            near_leaks.append((test_lines[i], train_corpus[j], float(row[j])))

    print(f"\n=== ANTI-LEAKAGE CHECK (test_text vs symptoms.phrases) ===")
    print(f"Exact normalized overlaps: {len(exact_leaks)}")
    print(f"High-similarity overlaps (char-ngram cosine > 0.92): {len(near_leaks)}")
    for t_txt, p_txt, sc in near_leaks[:5]:
        print(f"  - [{sc:.3f}] test='{t_txt}' ~ phrase='{p_txt}'")


def export_manual_review_csv(symptoms: list[dict], out_path: Path) -> None:
    """Exports all phrases into a review spreadsheet for 100% manual audit (Spec 3.2)."""
    with out_path.open("w", encoding="utf-8-sig", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(["symptom_id", "symptom_name", "group", "is_context", "phrase_idx", "phrase", "approved (1/0)", "reviewer_note"])
        for sym in symptoms:
            for idx, phrase in enumerate(sym["phrases"], start=1):
                writer.writerow([
                    sym["id"],
                    sym["name"],
                    sym["group"],
                    sym["is_context"],
                    idx,
                    phrase,
                    "",
                    "",
                ])
    print(f"Exported manual review worksheet to {out_path}")


def main() -> int:
    parser = argparse.ArgumentParser(description="Validate and clean Trekking medical datasets")
    parser.add_argument("--dedup", action="store_true", help="Run semantic/ngram deduplication (>0.90)")
    parser.add_argument("--use-embeddings", action="store_true", help="Use E5 embeddings for dedup instead of char TF-IDF")
    parser.add_argument("--apply", action="store_true", help="Write deduplicated phrases back to symptoms.json")
    parser.add_argument("--export-review", action="store_true", help="Export review_phrases.csv for manual audit")
    args = parser.parse_args()

    _, symptoms, _, _ = validate_schemas()

    if args.dedup:
        symptoms, removed = deduplicate_phrases(
            symptoms,
            threshold=0.90,
            use_embeddings=args.use_embeddings,
        )
        print(f"\nDeduplication (>0.90) identified {removed} redundant phrase(s).")
        if args.apply and removed > 0:
            config.SYMPTOMS_PATH.write_text(
                json.dumps(symptoms, ensure_ascii=False, indent=2),
                encoding="utf-8",
            )
            print(f"Updated {config.SYMPTOMS_PATH}.")

    check_data_leakage(symptoms)

    if args.export_review:
        export_manual_review_csv(symptoms, config.DATA_DIR / "review_phrases.csv")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
