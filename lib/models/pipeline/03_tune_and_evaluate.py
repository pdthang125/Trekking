"""Tune extraction thresholds on dev_text.jsonl and evaluate acceptance criteria
on test_text.jsonl and test_rank.jsonl (Spec Section 7).

Acceptance criteria targets:
  - Symptom Extraction Recall >= 90%
  - Symptom Extraction Precision >= 85%
  - Negated clauses misclassified as positive < 5%
  - Top-5 General Disease Ranking Accuracy >= 90%
  - Top-5 Dangerous Disease Ranking Accuracy >= 98%

Usage:
  python 03_tune_and_evaluate.py --skip-tier3
  python 03_tune_and_evaluate.py --local-only
  python 03_tune_and_evaluate.py
"""

from __future__ import annotations

import argparse
import json
from dataclasses import dataclass
from pathlib import Path

import numpy as np

import config
from extractor_and_ranker import (
    DiseaseRanker,
    HybridSymptomExtractor,
    Tier1DictionaryExtractor,
    Tier2TfidfExtractor,
    Tier3EmbeddingExtractor,
    load_diseases,
    load_matrix,
    load_symptoms,
)
from text_processing import segment_and_tag_clauses


@dataclass
class ExtractionMetrics:
    recall: float
    precision: float
    f1: float
    negation_fp_rate: float
    tp: int
    fp: int
    fn: int
    neg_total: int
    neg_misclassified_positive: int
    tier_counts: dict[int, int]


def evaluate_extraction(
    extractor: HybridSymptomExtractor,
    jsonl_path: Path,
) -> ExtractionMetrics:
    records = [
        json.loads(ln)
        for ln in jsonl_path.read_text(encoding="utf-8").splitlines()
        if ln.strip()
    ]

    tp = 0
    fp = 0
    fn = 0
    neg_total = 0
    neg_misclassified_pos = 0
    tier_counts = {1: 0, 2: 0, 3: 0}

    for rec in records:
        text = rec["text"]
        gold = {(lbl["id"], bool(lbl["negated"])) for lbl in rec["labels"]}
        preds_list = extractor.extract(text)
        preds = {(p.symptom_id, p.is_negated) for p in preds_list}
        pred_by_id = {p.symptom_id: p for p in preds_list}

        for p in preds_list:
            tier_counts[p.tier] = tier_counts.get(p.tier, 0) + 1

        tp += len(gold & preds)
        fp += len(preds - gold)
        fn += len(gold - preds)

        for sid, is_neg in gold:
            if is_neg:
                neg_total += 1
                pred = pred_by_id.get(sid)
                if pred is not None and not pred.is_negated:
                    neg_misclassified_pos += 1

    precision = tp / max(tp + fp, 1)
    recall = tp / max(tp + fn, 1)
    f1 = (2 * precision * recall) / max(precision + recall, 1e-12)
    neg_fp_rate = neg_misclassified_pos / max(neg_total, 1)
    return ExtractionMetrics(
        recall=recall,
        precision=precision,
        f1=f1,
        negation_fp_rate=neg_fp_rate,
        tp=tp,
        fp=fp,
        fn=fn,
        neg_total=neg_total,
        neg_misclassified_positive=neg_misclassified_pos,
        tier_counts=tier_counts,
    )


def tune_thresholds(
    tier1: Tier1DictionaryExtractor,
    tier2: Tier2TfidfExtractor,
    tier3: Tier3EmbeddingExtractor | None,
) -> tuple[float, float, ExtractionMetrics]:
    """Grid-searches theta_tfidf (and theta_emb if tier3 present) on dev_text.jsonl."""
    # Pre-cache dev records, clauses, tier1/tier2 scores, and tier3 embeddings for fast grid search
    dev_records = [
        json.loads(ln)
        for ln in config.DEV_TEXT_PATH.read_text(encoding="utf-8").splitlines()
        if ln.strip()
    ]

    best_f1 = -1.0
    best_theta_tfidf = config.DEFAULT_THETA_TFIDF
    best_theta_emb = config.DEFAULT_THETA_EMB

    tfidf_grid = [round(x, 2) for x in np.arange(0.28, 0.66, 0.02)]
    emb_grid = [round(x, 2) for x in np.arange(0.74, 0.99, 0.02)] if tier3 is not None else [config.DEFAULT_THETA_EMB]

    # Step A: tune theta_tfidf (with default/disabled tier3 or combined)
    if tier3 is None:
        for th_t in tfidf_grid:
            ext = HybridSymptomExtractor(tier1, tier2, None, theta_tfidf=th_t)
            m = evaluate_extraction(ext, config.DEV_TEXT_PATH)
            # Prefer Recall >= 0.90 and highest F1
            score = m.f1 + (0.05 if m.recall >= 0.90 and m.precision >= 0.85 else 0.0)
            if score > best_f1:
                best_f1 = score
                best_theta_tfidf = th_t
    else:
        from extractor_and_ranker import _has_meaningful_content

        # Precompute Tier 1 hits, Tier 2 score dicts, and Tier 3 score dicts per clause
        cached_clauses = []
        for rec in dev_records:
            clauses = segment_and_tag_clauses(rec["text"])
            t1_list = [tier1.match(c) for c in clauses]
            t2_list = [tier2.score_clause(c) if not t1 else {} for c, t1 in zip(clauses, t1_list)]
            t3_list = []
            need_idx = [i for i, t1 in enumerate(t1_list) if not t1 and _has_meaningful_content(clauses[i])]
            t3_embs = tier3.encode_queries([clauses[i].normalized_text for i in need_idx]) if need_idx else None
            emb_map = {}
            for pos, i in enumerate(need_idx):
                emb_map[i] = tier3.score_query_embedding(t3_embs[pos])
            for i in range(len(clauses)):
                t3_list.append(emb_map.get(i, {}))
            gold = {(lbl["id"], bool(lbl["negated"])) for lbl in rec["labels"]}
            cached_clauses.append((clauses, t1_list, t2_list, t3_list, gold))

        from extractor_and_ranker import _select_top_matches

        for th_t in tfidf_grid:
            for th_e in emb_grid:
                tp = fp = fn = 0
                for clauses, t1_list, t2_list, t3_list, gold in cached_clauses:
                    # Match the runtime's single best observation per symptom.
                    best = {}
                    for c, t1, t2, t3 in zip(clauses, t1_list, t2_list, t3_list):
                        tier, hits = 1, t1
                        if not hits:
                            tier, hits = 2, _select_top_matches(t2, th_t)
                        if not hits:
                            tier, hits = 3, _select_top_matches(t3, th_e)
                        for sid, similarity in hits:
                            key = (tier, -similarity)
                            if sid not in best or key < best[sid][0]:
                                best[sid] = (key, c.is_negated)
                    preds = {(sid, negated) for sid, (_, negated) in best.items()}
                    tp += len(gold & preds)
                    fp += len(preds - gold)
                    fn += len(gold - preds)
                prec = tp / max(tp + fp, 1)
                rec_val = tp / max(tp + fn, 1)
                f1 = (2 * prec * rec_val) / max(prec + rec_val, 1e-12)
                score = f1 + (0.05 if rec_val >= 0.90 and prec >= 0.85 else 0.0)
                if score > best_f1:
                    best_f1 = score
                    best_theta_tfidf = th_t
                    best_theta_emb = th_e

    best_ext = HybridSymptomExtractor(
        tier1, tier2, tier3, theta_tfidf=best_theta_tfidf, theta_emb=best_theta_emb
    )
    dev_metrics = evaluate_extraction(best_ext, config.DEV_TEXT_PATH)
    return best_theta_tfidf, best_theta_emb, dev_metrics


def evaluate_ranking(ranker: DiseaseRanker) -> dict:
    records = [
        json.loads(ln)
        for ln in config.TEST_RANK_PATH.read_text(encoding="utf-8").splitlines()
        if ln.strip()
    ]
    disease_by_id = {d.id: d for d in ranker.diseases}

    total_general = 0
    top5_general = 0
    top1_general = 0
    total_danger = 0
    top5_danger = 0
    top1_danger = 0
    misses: list[dict] = []

    for rec in records:
        tgt = rec["target_disease_id"]
        is_danger = disease_by_id[tgt].is_dangerous
        ranked = ranker.rank(rec["present_ids"], rec["negated_ids"], top_k=5)
        ranked_ids = [r.disease_id for r in ranked]
        hit5 = tgt in ranked_ids
        hit1 = bool(ranked_ids) and ranked_ids[0] == tgt

        if is_danger:
            total_danger += 1
            if hit5:
                top5_danger += 1
            if hit1:
                top1_danger += 1
        else:
            total_general += 1
            if hit5:
                top5_general += 1
            if hit1:
                top1_general += 1

        if not hit5:
            misses.append({
                "target": tgt,
                "is_dangerous": is_danger,
                "present": rec["present_ids"],
                "negated": rec["negated_ids"],
                "got_top5": ranked_ids,
            })

    total_all = total_general + total_danger
    top5_all = top5_general + top5_danger
    return {
        "total_cases": total_all,
        "top5_all": top5_all / max(total_all, 1),
        "top5_general": top5_general / max(total_general, 1),
        "top1_general": top1_general / max(total_general, 1),
        "total_general": total_general,
        "top5_danger": top5_danger / max(total_danger, 1),
        "top1_danger": top1_danger / max(total_danger, 1),
        "total_danger": total_danger,
        "misses": misses,
    }


def print_extraction_report(name: str, m: ExtractionMetrics) -> None:
    print(f"\n=== EXTRACTION REPORT: {name} ===")
    print(f"Recall:            {m.recall * 100:6.2f}%  (Target >= 90.00%)")
    print(f"Precision:         {m.precision * 100:6.2f}%  (Target >= 85.00%)")
    print(f"F1 Score:          {m.f1 * 100:6.2f}%")
    print(
        f"Negation FP Rate:  {m.negation_fp_rate * 100:6.2f}%  "
        f"({m.neg_misclassified_positive}/{m.neg_total}, Target < 5.00%)"
    )
    print(f"TP={m.tp}  FP={m.fp}  FN={m.fn}  | Tier hits: {m.tier_counts}")


def print_error_samples(extractor: HybridSymptomExtractor, jsonl_path: Path, limit: int = 12) -> None:
    records = [
        json.loads(ln)
        for ln in jsonl_path.read_text(encoding="utf-8").splitlines()
        if ln.strip()
    ]
    shown = 0
    print(f"\n--- Sample Extraction Errors on {jsonl_path.name} (up to {limit}) ---")
    for rec in records:
        gold = {(lbl["id"], bool(lbl["negated"])) for lbl in rec["labels"]}
        preds = {(p.symptom_id, p.is_negated) for p in extractor.extract(rec["text"])}
        if gold != preds:
            print(f"TEXT: {rec['text']}")
            print(f"  Missing: {sorted(gold - preds)}")
            print(f"  Extra:   {sorted(preds - gold)}")
            shown += 1
            if shown >= limit:
                break


def main() -> int:
    parser = argparse.ArgumentParser(description="Tune thresholds and evaluate Spec Section 7 KPIs")
    parser.add_argument("--skip-tier3", action="store_true", help="Evaluate Tier 1 + Tier 2 only (offline mode)")
    parser.add_argument("--local-only", action="store_true", help="Load E5 model from local cache only")
    parser.add_argument("--show-errors", type=int, default=10, help="Number of extraction errors to display")
    args = parser.parse_args()

    symptoms = load_symptoms()
    diseases = load_diseases()
    matrix = load_matrix()

    tier1 = Tier1DictionaryExtractor(symptoms)
    tier2 = Tier2TfidfExtractor(symptoms)
    tier3 = None
    if not args.skip_tier3:
        print(f"Loading Tier 3 model ({config.E5_MODEL_ID})...")
        tier3 = Tier3EmbeddingExtractor(symptoms, local_files_only=args.local_only)

    print("Tuning thresholds on dev_text.jsonl...")
    th_tfidf, th_emb, dev_m = tune_thresholds(tier1, tier2, tier3)
    print(f"Best thresholds: theta_tfidf={th_tfidf:.2f}, theta_emb={th_emb:.2f}")
    print_extraction_report("dev_text.jsonl", dev_m)

    extractor = HybridSymptomExtractor(
        tier1, tier2, tier3, theta_tfidf=th_tfidf, theta_emb=th_emb
    )
    test_m = evaluate_extraction(extractor, config.TEST_TEXT_PATH)
    print_extraction_report("test_text.jsonl", test_m)
    if args.show_errors > 0:
        print_error_samples(extractor, config.TEST_TEXT_PATH, limit=args.show_errors)

    ranker = DiseaseRanker(diseases, matrix)
    rank_res = evaluate_ranking(ranker)
    print("\n=== DISEASE RANKING REPORT: test_rank.jsonl ===")
    print(f"Total cases:               {rank_res['total_cases']}")
    print(
        f"Top-5 General Accuracy:    {rank_res['top5_general'] * 100:6.2f}%  "
        f"(Top-1: {rank_res['top1_general'] * 100:5.2f}%, Target Top-5 >= 90.00%)"
    )
    print(
        f"Top-5 Dangerous Accuracy:  {rank_res['top5_danger'] * 100:6.2f}%  "
        f"(Top-1: {rank_res['top1_danger'] * 100:5.2f}%, Target Top-5 >= 98.00%)"
    )
    print(f"Top-5 Overall Accuracy:    {rank_res['top5_all'] * 100:6.2f}%")
    if rank_res["misses"]:
        print("\nRanking Misses:")
        for m in rank_res["misses"]:
            print(f"  - {m}")

    # Save tuned config
    tuned_payload = {
        "theta_tfidf": th_tfidf,
        "theta_emb": th_emb,
        "tier3_enabled_during_tuning": tier3 is not None,
        "dev_metrics": {
            "recall": round(dev_m.recall, 4),
            "precision": round(dev_m.precision, 4),
            "f1": round(dev_m.f1, 4),
            "negation_fp_rate": round(dev_m.negation_fp_rate, 4),
        },
        "test_metrics": {
            "recall": round(test_m.recall, 4),
            "precision": round(test_m.precision, 4),
            "f1": round(test_m.f1, 4),
            "negation_fp_rate": round(test_m.negation_fp_rate, 4),
            "top5_general_acc": round(rank_res["top5_general"], 4),
            "top5_danger_acc": round(rank_res["top5_danger"], 4),
        },
    }
    config.TUNED_CONFIG_PATH.write_text(
        json.dumps(tuned_payload, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )
    print(f"\nSaved tuned configuration to {config.TUNED_CONFIG_PATH}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
