"""Python reference implementation of the 3-tier extractor and Log-Odds ranker.

Used for threshold tuning (`03_tune_and_evaluate.py`) and asset validation
(`04_export_onnx_and_assets.py`). Mirrors the Dart engine 1:1.
"""

from __future__ import annotations

import csv
import json
import math
import re
from dataclasses import dataclass
from pathlib import Path
from typing import Iterable

import numpy as np
from sklearn.feature_extraction.text import TfidfVectorizer

import config
from text_processing import (
    PreprocessedClause,
    clean_for_matching,
    normalize_text,
    segment_and_tag_clauses,
    strip_vietnamese_diacritics,
)

# Stopwords that alone must never trigger Tier 2/3 matching
_STOPWORD_ONLY_TOKENS = {
    "không", "chưa", "chẳng", "chả", "có", "bị", "bị", "vẫn", "đang", "rất", "quá",
    "lắm", "thôi", "nhé", "ạ", "à", "ơi", "rồi", "nữa", "gì", "cả", "hết",
    "khong", "chua", "chang", "co", "bi", "van", "dang", "rat", "qua", "lam",
    "thoi", "roi", "nua", "gi", "ca", "het",
}


@dataclass(frozen=True)
class SymptomSpec:
    id: str
    name: str
    group: str
    is_context: bool
    synonyms: list[str]
    phrases: list[str]


@dataclass(frozen=True)
class DiseaseSpec:
    id: str
    name: str
    category: str
    short_desc: str
    is_dangerous: bool
    required_contexts: list[str]


@dataclass(frozen=True)
class ExtractedSymptom:
    symptom_id: str
    score: float
    is_negated: bool
    tier: int
    matched_clause: str


@dataclass(frozen=True)
class RankedDisease:
    disease_id: str
    name: str
    category: str
    is_dangerous: bool
    score: float
    llr_score: float
    matched_present_ids: list[str]
    matched_negated_ids: list[str]
    missing_required_contexts: list[str]


def load_symptoms(path: Path = config.SYMPTOMS_PATH) -> list[SymptomSpec]:
    raw = json.loads(path.read_text(encoding="utf-8"))
    return [SymptomSpec(**item) for item in raw]


def load_diseases(path: Path = config.DISEASES_PATH) -> list[DiseaseSpec]:
    raw = json.loads(path.read_text(encoding="utf-8"))
    return [DiseaseSpec(**item) for item in raw]


def load_matrix(
    path: Path = config.MATRIX_PATH,
) -> dict[str, dict[str, float]]:
    """Returns mapping: disease_id -> {symptom_id -> probability}."""
    matrix: dict[str, dict[str, float]] = {}
    with path.open("r", encoding="utf-8", newline="") as f:
        reader = csv.DictReader(f)
        for row in reader:
            d_id = row["disease_id"].strip()
            s_id = row["symptom_id"].strip()
            freq = row["frequency_level"].strip()
            if freq not in config.FREQUENCY_WEIGHTS:
                raise ValueError(f"Unknown frequency_level '{freq}' for ({d_id}, {s_id})")
            matrix.setdefault(d_id, {})[s_id] = config.FREQUENCY_WEIGHTS[freq]
    return matrix


class Tier1DictionaryExtractor:
    """Longest non-overlapping word-boundary match against name/synonyms & regex rules."""

    def __init__(self, symptoms: list[SymptomSpec]) -> None:
        self.patterns: list[tuple[str, int, re.Pattern[str], re.Pattern[str]]] = []
        raw_entries: list[tuple[str, str, str]] = []
        for s in symptoms:
            # Split compound display names by "/" for concise synonym addition, plus explicit synonyms
            name_parts = [p.strip() for p in s.name.split("/") if len(p.strip()) >= 4 and "(" not in p]
            terms = name_parts + list(s.synonyms)
            for term in terms:
                norm_term = clean_for_matching(normalize_text(term, expand_abbrev=False))
                if not norm_term or len(norm_term) < 3:
                    continue
                ascii_term = strip_vietnamese_diacritics(norm_term)
                raw_entries.append((s.id, norm_term, ascii_term))

        # Sort longest phrases first so specific symptoms suppress generic substrings
        raw_entries.sort(key=lambda x: len(x[1]), reverse=True)
        for s_id, norm_term, ascii_term in raw_entries:
            pat_norm = re.compile(rf"(?<!\w){re.escape(norm_term)}(?!\w)", flags=re.UNICODE)
            pat_ascii = re.compile(rf"(?<!\w){re.escape(ascii_term)}(?!\w)", flags=re.UNICODE)
            self.patterns.append((s_id, len(norm_term), pat_norm, pat_ascii))

        # Context regex patterns for numerical / gapped expressions (e.g., high altitude "3100m", snake "rắn ... cắn")
        self._extra_regexes: list[tuple[str, re.Pattern[str], re.Pattern[str]]] = [
            (
                "ctx_hot_sun",
                re.compile(r"\bdưới nắng\b", flags=re.UNICODE),
                re.compile(r"\bduoi nang\b", flags=re.UNICODE),
            ),
            (
                "ctx_trauma_fall",
                re.compile(r"\btrẹo (?:mắt cá|cổ) chân\b", flags=re.UNICODE),
                re.compile(r"\btreo (?:mat ca|co) chan\b", flags=re.UNICODE),
            ),
            (
                "ctx_high_altitude",
                re.compile(r"\b(?:2[5-9]\d\d|[3-8]\d\d\d)\s*(?:m|mét|met)\b", flags=re.UNICODE),
                re.compile(r"\b(?:2[5-9]\d\d|[3-8]\d\d\d)\s*(?:m|met)\b", flags=re.UNICODE),
            ),
            (
                "ctx_animal_bite",
                re.compile(r"\brắn\b(?:\s+\w+){0,4}\s+\b(?:cắn|mổ|đớp|táp)\b", flags=re.UNICODE),
                re.compile(r"\bran\b(?:\s+\w+){0,4}\s+\b(?:can|mo|dop|tap)\b", flags=re.UNICODE),
            ),
            (
                "ctx_insect_sting",
                re.compile(r"\b(?:ong|tổ ong|bọ cạp|rết|kiến)\b(?:\s+\w+){0,4}\s+\b(?:đốt|chích|cắn|kẹp)\b", flags=re.UNICODE),
                re.compile(r"\b(?:ong|to ong|bo cap|ret|kien)\b(?:\s+\w+){0,4}\s+\b(?:dot|chich|can|kep)\b", flags=re.UNICODE),
            ),
            (
                "sym_attached_worm_sucker",
                re.compile(r"\b(?:vắt|đỉa)\b(?:\s+\w+){0,3}\s+\b(?:bám|hút máu)\b", flags=re.UNICODE),
                re.compile(r"\b(?:vat|dia)\b(?:\s+\w+){0,3}\s+\b(?:bam|hut mau)\b", flags=re.UNICODE),
            ),
            (
                "sym_attached_tick",
                re.compile(r"\b(?:con\s+)?ve(?:\s+\w+){0,3}\s+\bbám\b", flags=re.UNICODE),
                re.compile(r"\b(?:con\s+)?ve(?:\s+\w+){0,3}\s+\bbam\b", flags=re.UNICODE),
            ),
            (
                "sym_headache",
                re.compile(r"\bđầu\b(?:\s+\w+){0,2}\s+\b(?:đau|nhức)\b", flags=re.UNICODE),
                re.compile(r"\bdau\b(?:\s+\w+){0,2}\s+\b(?:dau|nhuc)\b", flags=re.UNICODE),
            ),
            (
                "sym_bloody_mucus_stool",
                re.compile(r"\b(?:phân\b(?:\s+\w+){0,4}\s+\b(?:có\s+máu|máu\s+nhầy|nhầy\s+máu|lẫn\s+máu)|máu\s+trong\s+phân)\b", flags=re.UNICODE),
                re.compile(r"\b(?:phan\b(?:\s+\w+){0,4}\s+\b(?:co\s+mau|mau\s+nhay|nhay\s+mau|lan\s+mau)|mau\s+trong\s+phan)\b", flags=re.UNICODE),
            ),
            (
                "sym_burn_blister_redness",
                re.compile(r"\b(?:da\s+)?đỏ\s+rát\s+phồng\s+rộp\b|\bphồng\s+rộp\s+đỏ\s+rát\b", flags=re.UNICODE),
                re.compile(r"\b(?:da\s+)?do\s+rat\s+phong\s+rop\b|\bphong\s+rop\s+do\s+rat\b", flags=re.UNICODE),
            ),
        ]

    @staticmethod
    def _overlaps(span: tuple[int, int], occupied: list[tuple[int, int]]) -> bool:
        s, e = span
        for os, oe in occupied:
            if s < oe and e > os:
                return True
        return False

    def match(self, clause: PreprocessedClause) -> list[tuple[str, float]]:
        is_pure_ascii = clause.normalized_text == clause.no_diacritics_text
        occupied_norm: list[tuple[int, int]] = []
        occupied_ascii: list[tuple[int, int]] = []
        matched_symptoms: dict[str, int] = {}

        # 1) Check gapped clinical regexes first (record hit & occupy matched span
        # for sub-span deduplication when appropriate)
        for s_id, pat_norm, pat_ascii in self._extra_regexes:
            m = pat_norm.search(clause.normalized_text)
            if m is not None:
                matched_symptoms[s_id] = max(matched_symptoms.get(s_id, 0), len(m.group(0)))
                if s_id in ("sym_bloody_mucus_stool", "sym_burn_blister_redness", "sym_headache"):
                    occupied_norm.append(m.span())
                    occupied_ascii.append(m.span())
            elif is_pure_ascii:
                m2 = pat_ascii.search(clause.no_diacritics_text)
                if m2 is not None:
                    matched_symptoms[s_id] = max(matched_symptoms.get(s_id, 0), len(m2.group(0)))
                    if s_id in ("sym_bloody_mucus_stool", "sym_burn_blister_redness", "sym_headache"):
                        occupied_ascii.append(m2.span())

        # 2) Longest non-overlapping exact/boundary dictionary matching
        for s_id, term_len, pat_norm, pat_ascii in self.patterns:
            m_norm = pat_norm.search(clause.normalized_text)
            if m_norm is not None:
                if not self._overlaps(m_norm.span(), occupied_norm):
                    occupied_norm.append(m_norm.span())
                    occupied_ascii.append(m_norm.span())
                    matched_symptoms[s_id] = max(matched_symptoms.get(s_id, 0), term_len)
                continue

            if is_pure_ascii or term_len >= 6:
                m_asc = pat_ascii.search(clause.no_diacritics_text)
                if m_asc is not None and not self._overlaps(m_asc.span(), occupied_ascii):
                    occupied_ascii.append(m_asc.span())
                    matched_symptoms[s_id] = max(matched_symptoms.get(s_id, 0), term_len)

        if not matched_symptoms:
            return []

        ordered = sorted(matched_symptoms.items(), key=lambda kv: kv[1], reverse=True)
        return [(s_id, 1.0) for s_id, _ in ordered]


def _has_meaningful_content(clause: PreprocessedClause) -> bool:
    tokens = clause.normalized_text.split()
    non_stop = [t for t in tokens if t not in _STOPWORD_ONLY_TOKENS and len(t) >= 2]
    return len(non_stop) >= 1 and len(clause.normalized_text) >= 4


class Tier2TfidfExtractor:
    """Character N-gram (3-5) TF-IDF cosine similarity against pre-indexed phrases."""

    def __init__(self, symptoms: list[SymptomSpec]) -> None:
        corpus: list[str] = []
        phrase_to_symptom: list[str] = []

        for s in symptoms:
            items = list(dict.fromkeys([s.name] + s.synonyms + s.phrases))
            seen_norm: set[str] = set()
            for p in items:
                p_norm = clean_for_matching(normalize_text(p, expand_abbrev=True))
                if p_norm and p_norm not in seen_norm:
                    seen_norm.add(p_norm)
                    corpus.append(p_norm)
                    phrase_to_symptom.append(s.id)
                p_ascii = strip_vietnamese_diacritics(p_norm)
                if p_ascii and p_ascii not in seen_norm:
                    seen_norm.add(p_ascii)
                    corpus.append(p_ascii)
                    phrase_to_symptom.append(s.id)

        self.phrase_texts = corpus
        self.phrase_to_symptom = phrase_to_symptom
        self.vectorizer = TfidfVectorizer(
            analyzer="char_wb",
            ngram_range=(config.TFIDF_NGRAM_MIN, config.TFIDF_NGRAM_MAX),
            max_features=config.TFIDF_MAX_FEATURES,
            min_df=config.TFIDF_MIN_DF,
            sublinear_tf=config.TFIDF_SUBLINEAR_TF,
            norm="l2",
            dtype=np.float32,
        )
        self.phrase_matrix = self.vectorizer.fit_transform(corpus)

    def score_clause(self, clause: PreprocessedClause) -> dict[str, float]:
        if not _has_meaningful_content(clause):
            return {}
        queries = [clause.normalized_text]
        if clause.no_diacritics_text != clause.normalized_text:
            queries.append(clause.no_diacritics_text)
        q_mat = self.vectorizer.transform(queries)
        sims = (q_mat @ self.phrase_matrix.T).toarray()
        max_phrase_sims = sims.max(axis=0)

        best_per_symptom: dict[str, float] = {}
        for idx, sim in enumerate(max_phrase_sims):
            s_id = self.phrase_to_symptom[idx]
            val = float(sim)
            if val > best_per_symptom.get(s_id, -1.0):
                best_per_symptom[s_id] = val
        return best_per_symptom


class Tier3EmbeddingExtractor:
    """Semantic cosine matcher backed by `intfloat/multilingual-e5-small`."""

    def __init__(
        self,
        symptoms: list[SymptomSpec],
        model_name: str = config.E5_MODEL_ID,
        device: str | None = None,
        local_files_only: bool = False,
    ) -> None:
        from sentence_transformers import SentenceTransformer

        self.model = SentenceTransformer(
            model_name,
            device=device,
            local_files_only=local_files_only,
        )
        passages: list[str] = []
        phrase_to_symptom: list[str] = []

        for s in symptoms:
            items = list(dict.fromkeys([s.name] + s.synonyms + s.phrases))
            for p in items:
                p_clean = normalize_text(p, expand_abbrev=False)
                if p_clean:
                    passages.append(f"passage: {p_clean}")
                    phrase_to_symptom.append(s.id)

        self.phrase_to_symptom = phrase_to_symptom
        self.passage_embeddings = self.model.encode(
            passages,
            normalize_embeddings=True,
            batch_size=64,
            show_progress_bar=False,
        ).astype(np.float32)

    def encode_queries(self, texts: list[str]) -> np.ndarray:
        prefixed = [f"query: {t}" for t in texts]
        return self.model.encode(
            prefixed,
            normalize_embeddings=True,
            batch_size=32,
            show_progress_bar=False,
        ).astype(np.float32)

    def score_query_embedding(self, query_emb: np.ndarray) -> dict[str, float]:
        sims = self.passage_embeddings @ query_emb
        best_per_symptom: dict[str, float] = {}
        for idx, sim in enumerate(sims):
            s_id = self.phrase_to_symptom[idx]
            val = float(sim)
            if val > best_per_symptom.get(s_id, -1.0):
                best_per_symptom[s_id] = val
        return best_per_symptom


def _select_top_matches(
    scores_by_symptom: dict[str, float],
    threshold: float,
) -> list[tuple[str, float]]:
    """Selects up to 2 symptoms >= threshold within TOP_SCORE_MARGIN (Spec 4.1)."""
    filtered = [
        (s_id, sc)
        for s_id, sc in scores_by_symptom.items()
        if sc >= threshold
    ]
    if not filtered:
        return []
    filtered.sort(key=lambda kv: kv[1], reverse=True)
    top_id, top_score = filtered[0]
    selected = [(top_id, top_score)]
    if len(filtered) > 1:
        second_id, second_score = filtered[1]
        if (top_score - second_score) <= config.TOP_SCORE_MARGIN:
            selected.append((second_id, second_score))
    return selected[: config.MAX_MATCHES_PER_CLAUSE]


class HybridSymptomExtractor:
    """Runs Tier 1 -> Tier 2 -> Tier 3 sequentially per clause."""

    def __init__(
        self,
        tier1: Tier1DictionaryExtractor,
        tier2: Tier2TfidfExtractor,
        tier3: Tier3EmbeddingExtractor | None = None,
        theta_tfidf: float = config.DEFAULT_THETA_TFIDF,
        theta_emb: float = config.DEFAULT_THETA_EMB,
    ) -> None:
        self.tier1 = tier1
        self.tier2 = tier2
        self.tier3 = tier3
        self.theta_tfidf = theta_tfidf
        self.theta_emb = theta_emb

    def extract(self, text: str) -> list[ExtractedSymptom]:
        clauses = segment_and_tag_clauses(text)
        aggregated: dict[str, ExtractedSymptom] = {}

        tier3_needed_indices: list[int] = []
        per_clause_prelim: list[list[tuple[str, float, int]]] = []

        for idx, clause in enumerate(clauses):
            t1_hits = self.tier1.match(clause)
            if t1_hits:
                per_clause_prelim.append([(sid, sc, 1) for sid, sc in t1_hits])
                continue

            t2_scores = self.tier2.score_clause(clause)
            t2_hits = _select_top_matches(t2_scores, self.theta_tfidf)
            if t2_hits:
                per_clause_prelim.append([(sid, sc, 2) for sid, sc in t2_hits])
                continue

            per_clause_prelim.append([])
            if self.tier3 is not None and _has_meaningful_content(clause):
                tier3_needed_indices.append(idx)

        if self.tier3 is not None and tier3_needed_indices:
            q_texts = [clauses[i].normalized_text for i in tier3_needed_indices]
            q_embs = self.tier3.encode_queries(q_texts)
            for list_pos, clause_idx in enumerate(tier3_needed_indices):
                t3_scores = self.tier3.score_query_embedding(q_embs[list_pos])
                t3_hits = _select_top_matches(t3_scores, self.theta_emb)
                per_clause_prelim[clause_idx] = [(sid, sc, 3) for sid, sc in t3_hits]

        for clause, hits in zip(clauses, per_clause_prelim):
            for sid, sc, tier in hits:
                cand = ExtractedSymptom(
                    symptom_id=sid,
                    score=sc,
                    is_negated=clause.is_negated,
                    tier=tier,
                    matched_clause=clause.raw_text,
                )
                prev = aggregated.get(sid)
                if prev is None or (cand.tier < prev.tier) or (
                    cand.tier == prev.tier and cand.score > prev.score
                ):
                    aggregated[sid] = cand

        return list(aggregated.values())


class DiseaseRanker:
    """Log-Odds + Context Gate disease ranker (Spec Section 4.2)."""

    def __init__(
        self,
        diseases: list[DiseaseSpec],
        matrix: dict[str, dict[str, float]],
    ) -> None:
        self.diseases = diseases
        self.matrix = matrix
        self.log_prior = math.log(1.0 / max(len(diseases), 1))

    def rank(
        self,
        present_ids: Iterable[str],
        negated_ids: Iterable[str],
        top_k: int = config.TOP_K_DISEASES,
        apply_min_threshold: bool = True,
    ) -> list[RankedDisease]:
        present_set = set(present_ids)
        negated_set = set(negated_ids) - present_set
        if not present_set:
            return []

        eps = config.SMOOTHING_EPSILON
        results: list[RankedDisease] = []

        for d in self.diseases:
            d_weights = self.matrix.get(d.id, {})
            llr = 0.0
            matched_present: list[str] = []
            matched_negated: list[str] = []

            for s_id in present_set:
                p_sd = d_weights.get(s_id, eps)
                if s_id in d_weights:
                    matched_present.append(s_id)
                llr += math.log(p_sd / eps)

            for s_id in negated_set:
                p_sd = d_weights.get(s_id, eps)
                if s_id in d_weights:
                    matched_negated.append(s_id)
                llr += math.log((1.0 - p_sd) / (1.0 - eps))

            if d.is_dangerous and len(matched_present) >= config.DANGER_MIN_MATCHES:
                llr += config.DANGER_BETA

            missing_ctx: list[str] = []
            if d.required_contexts:
                has_required = any(ctx in present_set for ctx in d.required_contexts)
                if not has_required:
                    missing_ctx = list(d.required_contexts)
                    llr -= config.CONTEXT_PENALTY

            total_score = self.log_prior + llr
            has_core_match = any(
                d_weights[s_id] == config.FREQUENCY_WEIGHTS["very_common"]
                for s_id in matched_present
            )
            if apply_min_threshold and (
                missing_ctx or not has_core_match or llr < config.MIN_LLR_THRESHOLD
            ):
                continue

            results.append(
                RankedDisease(
                    disease_id=d.id,
                    name=d.name,
                    category=d.category,
                    is_dangerous=d.is_dangerous,
                    score=total_score,
                    llr_score=llr,
                    matched_present_ids=matched_present,
                    matched_negated_ids=matched_negated,
                    missing_required_contexts=missing_ctx,
                )
            )

        results.sort(
            key=lambda r: (r.score, len(r.matched_present_ids), int(r.is_dangerous)),
            reverse=True,
        )
        return results[:top_k]
