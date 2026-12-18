"""Export ONNX INT8 model, SentencePiece vocab, precomputed TF-IDF/Embedding
binary assets, and 100-sentence Python-vs-Dart parity test cases.

Binary Formats (little-endian):
  1) `tfidf_index.bin`:
     - Header: magic "TFID" (4 bytes), version uint32 (1), num_phrases uint32,
       num_terms uint32, ngram_min uint32, ngram_max uint32, sublinear_tf uint8 (1)
     - Phrase->Symptom index table: uint16[num_phrases]
     - Vocabulary + IDF + Inverted Index entries per term:
         term_utf8_len uint16, term_utf8 bytes, idf float32, posting_len uint32,
         posting_phrase_idx uint16[posting_len], posting_weight float32[posting_len]
     - Note: storing IDF + pre-normalized CSR postings makes Dart TF-IDF cosine
       100% mathematically identical to scikit-learn TfidfVectorizer!

  2) `symptom_embeddings_f32.bin`:
     - Header: magic "EMBF" (4 bytes), version uint32 (1), num_phrases uint32, dim uint32
     - Phrase->Symptom index table: uint16[num_phrases]
     - Embeddings: float32[num_phrases * dim]

  3) `symptom_embeddings_int8.bin`:
     - Header: magic "EMB8" (4 bytes), version uint32 (1), num_phrases uint32, dim uint32
     - Phrase->Symptom index table: uint16[num_phrases]
     - Per-vector quantization scales: float32[num_phrases] (max(|v|) / 127.0)
     - Quantized vectors: int8[num_phrases * dim]

Usage:
  python 04_export_onnx_and_assets.py --tfidf-only
  python 04_export_onnx_and_assets.py
"""

from __future__ import annotations

import argparse
import json
import struct
from pathlib import Path

import numpy as np

import config
from extractor_and_ranker import Tier2TfidfExtractor, load_symptoms
from text_processing import normalize_text


def export_tfidf_binary(
    tier2: Tier2TfidfExtractor,
    symptom_id_to_idx: dict[str, int],
    out_path: Path,
) -> None:
    """Exports inverted-index char n-gram TF-IDF binary for instant Dart loading."""
    vec = tier2.vectorizer
    vocab: dict[str, int] = vec.vocabulary_
    idf = vec.idf_.astype(np.float32)
    csc = tier2.phrase_matrix.tocsc()  # Fast column access per n-gram term

    num_phrases = len(tier2.phrase_to_symptom)
    num_terms = len(vocab)

    # Order terms by column index 0..num_terms-1
    inv_vocab = [""] * num_terms
    for term, col_idx in vocab.items():
        inv_vocab[col_idx] = term

    with out_path.open("wb") as f:
        f.write(b"TFID")
        f.write(
            struct.pack(
                "<IIIIIB",
                1,
                num_phrases,
                num_terms,
                config.TFIDF_NGRAM_MIN,
                config.TFIDF_NGRAM_MAX,
                1 if config.TFIDF_SUBLINEAR_TF else 0,
            )
        )
        # Phrase -> symptom index table
        p2s_indices = np.array(
            [symptom_id_to_idx[sid] for sid in tier2.phrase_to_symptom],
            dtype=np.uint16,
        )
        f.write(p2s_indices.tobytes())

        for col_idx in range(num_terms):
            term_bytes = inv_vocab[col_idx].encode("utf-8")
            start = csc.indptr[col_idx]
            end = csc.indptr[col_idx + 1]
            rows = csc.indices[start:end].astype(np.uint16)
            vals = csc.data[start:end].astype(np.float32)
            posting_len = len(rows)

            f.write(struct.pack("<HfI", len(term_bytes), float(idf[col_idx]), posting_len))
            f.write(term_bytes)
            if posting_len > 0:
                f.write(rows.tobytes())
                f.write(vals.tobytes())

    size_kb = out_path.stat().st_size / 1024.0
    print(f"[OK] Wrote {out_path} ({num_phrases} phrases, {num_terms} n-grams, {size_kb:.1f} KB)")


def export_onnx_int8_and_embeddings(
    build_dir: Path,
    symptoms: list,
    symptom_id_to_idx: dict[str, int],
    local_only: bool = False,
) -> None:
    import torch
    from transformers import AutoModel, AutoTokenizer

    print(f"Loading {config.E5_MODEL_ID} for ONNX export...")
    tokenizer = AutoTokenizer.from_pretrained(
        config.E5_MODEL_ID, local_files_only=local_only
    )
    model = AutoModel.from_pretrained(
        config.E5_MODEL_ID, local_files_only=local_only
    )
    model.eval()

    # 1. Export FP32 ONNX -> Dynamic INT8 ONNX
    fp32_onnx_path = build_dir / "e5_small_fp32.onnx"
    int8_onnx_path = build_dir / config.ONNX_INT8_NAME

    dummy_inputs = tokenizer(
        "query: khó thở quá",
        return_tensors="pt",
        max_length=config.E5_MAX_SEQ_LENGTH,
        padding="max_length",
        truncation=True,
    )

    class E5Wrapper(torch.nn.Module):
        def __init__(self, base_model):
            super().__init__()
            self.base = base_model

        def forward(self, input_ids, attention_mask):
            outputs = self.base(input_ids=input_ids, attention_mask=attention_mask)
            last_hidden = outputs.last_hidden_state
            mask_expanded = attention_mask.unsqueeze(-1).expand(last_hidden.size()).float()
            sum_emb = torch.sum(last_hidden * mask_expanded, dim=1)
            sum_mask = torch.clamp(mask_expanded.sum(dim=1), min=1e-9)
            emb = sum_emb / sum_mask
            return torch.nn.functional.normalize(emb, p=2, dim=1)

    wrapper = E5Wrapper(model)
    wrapper.eval()

    torch.onnx.export(
        wrapper,
        (dummy_inputs["input_ids"], dummy_inputs["attention_mask"]),
        str(fp32_onnx_path),
        input_names=["input_ids", "attention_mask"],
        output_names=["sentence_embedding"],
        dynamic_axes={
            "input_ids": {0: "batch_size", 1: "sequence_length"},
            "attention_mask": {0: "batch_size", 1: "sequence_length"},
            "sentence_embedding": {0: "batch_size"},
        },
        opset_version=14,
        dynamo=False,
    )
    print(f"[OK] Exported FP32 ONNX: {fp32_onnx_path}")

    from onnxruntime.quantization import QuantType, quantize_dynamic

    quantize_dynamic(
        model_input=str(fp32_onnx_path),
        model_output=str(int8_onnx_path),
        weight_type=QuantType.QInt8,
    )
    print(
        f"[OK] Quantized INT8 ONNX: {int8_onnx_path} "
        f"({int8_onnx_path.stat().st_size / (1024 * 1024):.1f} MB)"
    )

    # 2. Extract compact SentencePiece Unigram vocab JSON from HuggingFace tokenizer.json
    tok_save_dir = build_dir / "_hf_tokenizer_tmp"
    tokenizer.save_pretrained(str(tok_save_dir))
    hf_tok_json = json.loads((tok_save_dir / "tokenizer.json").read_text(encoding="utf-8"))

    sp_vocab_payload = {
        "model_type": hf_tok_json["model"]["type"],
        "unk_id": hf_tok_json["model"]["unk_id"],
        "bos_token_id": tokenizer.cls_token_id,
        "eos_token_id": tokenizer.sep_token_id,
        "pad_token_id": tokenizer.pad_token_id,
        "unk_token_id": tokenizer.unk_token_id,
        "max_seq_length": config.E5_MAX_SEQ_LENGTH,
        "normalizer": hf_tok_json.get("normalizer"),
        "pre_tokenizer": hf_tok_json.get("pre_tokenizer"),
        "vocab": hf_tok_json["model"]["vocab"],  # [[piece, score], ...]
    }
    sp_vocab_path = build_dir / config.SP_VOCAB_JSON_NAME
    sp_vocab_path.write_text(
        json.dumps(sp_vocab_payload, ensure_ascii=False),
        encoding="utf-8",
    )
    print(f"[OK] Exported SentencePiece vocab: {sp_vocab_path} ({len(sp_vocab_payload['vocab'])} pieces)")

    # 3. Precompute passage embeddings using the INT8 ONNX model so runtime matches!
    import onnxruntime as ort

    sess = ort.InferenceSession(str(int8_onnx_path), providers=["CPUExecutionProvider"])

    def encode_onnx(texts: list[str], batch_size: int = 32) -> np.ndarray:
        all_embs = []
        for start in range(0, len(texts), batch_size):
            batch = texts[start : start + batch_size]
            enc = tokenizer(
                batch,
                return_tensors="np",
                padding=True,
                truncation=True,
                max_length=config.E5_MAX_SEQ_LENGTH,
            )
            out = sess.run(
                ["sentence_embedding"],
                {
                    "input_ids": enc["input_ids"].astype(np.int64),
                    "attention_mask": enc["attention_mask"].astype(np.int64),
                },
            )[0]
            all_embs.append(out.astype(np.float32))
        return np.vstack(all_embs)

    passages: list[str] = []
    phrase_to_sid: list[str] = []
    for sym in symptoms:
        items = list(dict.fromkeys([sym.name] + sym.synonyms + sym.phrases))
        for p in items:
            clean = normalize_text(p, expand_abbrev=False)
            if clean:
                passages.append(f"passage: {clean}")
                phrase_to_sid.append(sym.id)

    embs = encode_onnx(passages)
    num_phrases, dim = embs.shape
    p2s_indices = np.array([symptom_id_to_idx[sid] for sid in phrase_to_sid], dtype=np.uint16)

    # Save Float32 binary
    f32_path = build_dir / config.EMB_F32_BIN_NAME
    with f32_path.open("wb") as f:
        f.write(b"EMBF")
        f.write(struct.pack("<III", 1, num_phrases, dim))
        f.write(p2s_indices.tobytes())
        f.write(embs.astype(np.float32).tobytes())
    print(f"[OK] Wrote {f32_path} ({f32_path.stat().st_size / (1024 * 1024):.2f} MB)")

    # Save INT8 symmetric quantized binary (Spec Section 5: Float32List / Int8List)
    int8_path = build_dir / config.EMB_INT8_BIN_NAME
    abs_max = np.max(np.abs(embs), axis=1)
    scales = np.where(abs_max > 0, abs_max / 127.0, 1.0).astype(np.float32)
    q_embs = np.clip(np.round(embs / scales[:, None]), -127, 127).astype(np.int8)
    with int8_path.open("wb") as f:
        f.write(b"EMB8")
        f.write(struct.pack("<III", 1, num_phrases, dim))
        f.write(p2s_indices.tobytes())
        f.write(scales.tobytes())
        f.write(q_embs.tobytes())
    print(f"[OK] Wrote {int8_path} ({int8_path.stat().st_size / (1024 * 1024):.2f} MB)")

    # 4. Generate 100-sentence Parity Test Cases (Spec Section 5)
    test_lines = [
        json.loads(ln)["text"]
        for ln in config.TEST_TEXT_PATH.read_text(encoding="utf-8").splitlines()
        if ln.strip()
    ][:100]
    parity_queries = [f"query: {normalize_text(t, expand_abbrev=True)}" for t in test_lines]
    parity_embs = encode_onnx(parity_queries)
    parity_cases = []
    for txt, q_txt, emb_vec in zip(test_lines, parity_queries, parity_embs):
        tok_out = tokenizer(
            q_txt,
            truncation=True,
            max_length=config.E5_MAX_SEQ_LENGTH,
            padding=False,
        )
        parity_cases.append(
            {
                "raw_text": txt,
                "query_text": q_txt,
                "input_ids": [int(x) for x in tok_out["input_ids"]],
                "attention_mask": [int(x) for x in tok_out["attention_mask"]],
                "embedding": [round(float(v), 6) for v in emb_vec],
            }
        )
    parity_path = build_dir / config.PARITY_CASES_NAME
    parity_path.write_text(
        json.dumps(parity_cases, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )
    print(f"[OK] Generated 100-sentence parity check suite: {parity_path}")


def main() -> int:
    parser = argparse.ArgumentParser(description="Build binary TF-IDF, ONNX INT8 model, and parity test cases")
    parser.add_argument("--tfidf-only", action="store_true", help="Only build offline TF-IDF index and manifest")
    parser.add_argument("--local-only", action="store_true", help="Use locally cached HuggingFace model")
    args = parser.parse_args()

    config.BUILD_DIR.mkdir(parents=True, exist_ok=True)
    symptoms = load_symptoms()
    symptom_id_to_idx = {s.id: i for i, s in enumerate(symptoms)}

    tier2 = Tier2TfidfExtractor(symptoms)
    export_tfidf_binary(tier2, symptom_id_to_idx, config.BUILD_DIR / config.TFIDF_BIN_NAME)

    # Save ordered symptom ID manifest so binary uint16 indices map 1:1 in Dart
    manifest = {
        "symptom_ids": [s.id for s in symptoms],
        "tuned_config": (
            json.loads(config.TUNED_CONFIG_PATH.read_text(encoding="utf-8"))
            if config.TUNED_CONFIG_PATH.exists()
            else {
                "theta_tfidf": config.DEFAULT_THETA_TFIDF,
                "theta_emb": config.DEFAULT_THETA_EMB,
            }
        ),
        "ranking_params": {
            "frequency_weights": config.FREQUENCY_WEIGHTS,
            "smoothing_epsilon": config.SMOOTHING_EPSILON,
            "danger_beta": config.DANGER_BETA,
            "danger_min_matches": config.DANGER_MIN_MATCHES,
            "context_penalty": config.CONTEXT_PENALTY,
            "min_llr_threshold": config.MIN_LLR_THRESHOLD,
            "top_k": config.TOP_K_DISEASES,
        },
    }
    manifest_path = config.BUILD_DIR / "assets_manifest.json"
    manifest_path.write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )
    print(f"[OK] Wrote {manifest_path}")

    if not args.tfidf_only:
        export_onnx_int8_and_embeddings(
            config.BUILD_DIR,
            symptoms,
            symptom_id_to_idx,
            local_only=args.local_only,
        )

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
