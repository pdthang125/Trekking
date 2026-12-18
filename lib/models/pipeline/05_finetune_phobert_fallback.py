"""Spec Section 7 Fallback Plan: Multi-label PhoBERT / ViSoBERT fine-tuning.

Run this script ONLY IF after optimizing Tier 1 dictionary, Tier 2 TF-IDF,
and Tier 3 `multilingual-e5-small` cosine thresholds, symptom extraction
Recall on `test_text.jsonl` remains below 90%.

Pipeline:
  1. Assemble ~3,000-4,000 training examples from `symptoms.json` + Groq
     `generated_compound_negated.jsonl` + `dev_text.jsonl` (never `test_text.jsonl`!).
  2. Fine-tune `vinai/phobert-base-v2` (or `uitnlp/visobert` for research scope)
     with BCEWithLogitsLoss on multi-label symptom classification.
  3. Export to ONNX + INT8 dynamic quantization to replace Tier 3.

Usage:
  python 05_finetune_phobert_fallback.py --model vinai/phobert-base-v2 --epochs 8
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path

import numpy as np
import torch
from torch.utils.data import Dataset

import config
from extractor_and_ranker import load_symptoms
from text_processing import normalize_text


class MultiLabelSymptomDataset(Dataset):
    def __init__(self, texts: list[str], labels: np.ndarray, tokenizer, max_len: int = 128):
        self.encodings = tokenizer(
            texts,
            truncation=True,
            padding="max_length",
            max_length=max_len,
            return_tensors="pt",
        )
        self.labels = torch.tensor(labels, dtype=torch.float32)

    def __len__(self) -> int:
        return len(self.labels)

    def __getitem__(self, idx: int) -> dict[str, torch.Tensor]:
        return {
            "input_ids": self.encodings["input_ids"][idx],
            "attention_mask": self.encodings["attention_mask"][idx],
            "labels": self.labels[idx],
        }


def build_training_corpus(symptoms: list) -> tuple[list[str], np.ndarray]:
    """Combines seed phrases, dev_text, and optional Groq compound sentences."""
    sid_to_idx = {s.id: i for i, s in enumerate(symptoms)}
    num_labels = len(symptoms)

    texts: list[str] = []
    label_rows: list[np.ndarray] = []

    for s in symptoms:
        idx = sid_to_idx[s.id]
        for p in s.synonyms + s.phrases:
            vec = np.zeros(num_labels, dtype=np.float32)
            vec[idx] = 1.0
            texts.append(normalize_text(p, expand_abbrev=True))
            label_rows.append(vec)

    # Add dev_text.jsonl (never test_text.jsonl!)
    for ln in config.DEV_TEXT_PATH.read_text(encoding="utf-8").splitlines():
        if not ln.strip():
            continue
        rec = json.loads(ln)
        vec = np.zeros(num_labels, dtype=np.float32)
        for lbl in rec["labels"]:
            if lbl["id"] in sid_to_idx:
                vec[sid_to_idx[lbl["id"]]] = 1.0
        texts.append(normalize_text(rec["text"], expand_abbrev=True))
        label_rows.append(vec)

    # Optionally include Groq compound/negated sentences if labeled
    comp_path = config.DATA_DIR / "generated_compound_negated.jsonl"
    if comp_path.exists():
        for ln in comp_path.read_text(encoding="utf-8").splitlines():
            if not ln.strip():
                continue
            rec = json.loads(ln)
            sids = rec.get("label_ids") or ([rec["seed_symptom_id"]] if "seed_symptom_id" in rec else [])
            vec = np.zeros(num_labels, dtype=np.float32)
            for sid in sids:
                if sid in sid_to_idx:
                    vec[sid_to_idx[sid]] = 1.0
            if vec.sum() > 0:
                texts.append(normalize_text(rec["text"], expand_abbrev=True))
                label_rows.append(vec)

    return texts, np.vstack(label_rows)


def main() -> int:
    parser = argparse.ArgumentParser(description="Fallback PhoBERT/ViSoBERT multi-label trainer")
    parser.add_argument("--model", default="vinai/phobert-base-v2", help="Backbone HF model")
    parser.add_argument("--epochs", type=int, default=8)
    parser.add_argument("--batch-size", type=int, default=16)
    parser.add_argument("--lr", type=float, default=2e-5)
    parser.add_argument("--dry-run", action="store_true", help="Inspect training corpus size without training")
    args = parser.parse_args()

    symptoms = load_symptoms()
    texts, y = build_training_corpus(symptoms)
    print(f"Prepared fallback corpus: {len(texts)} samples across {y.shape[1]} classes.")
    if args.dry_run:
        return 0

    from transformers import AutoModelForSequenceClassification, AutoTokenizer, Trainer, TrainingArguments

    tokenizer = AutoTokenizer.from_pretrained(args.model)
    model = AutoModelForSequenceClassification.from_pretrained(
        args.model,
        num_labels=y.shape[1],
        problem_type="multi_label_classification",
    )

    dataset = MultiLabelSymptomDataset(texts, y, tokenizer)
    out_dir = config.BUILD_DIR / "phobert_fallback"
    out_dir.mkdir(parents=True, exist_ok=True)

    train_args = TrainingArguments(
        output_dir=str(out_dir / "checkpoints"),
        num_train_epochs=args.epochs,
        per_device_train_batch_size=args.batch_size,
        learning_rate=args.lr,
        weight_decay=0.01,
        logging_steps=50,
        save_strategy="epoch",
        fp16=torch.cuda.is_available(),
    )
    trainer = Trainer(model=model, args=train_args, train_dataset=dataset)
    trainer.train()

    # Export to ONNX + INT8
    model.eval()
    model.cpu()
    dummy = tokenizer("khó thở quá", return_tensors="pt", padding="max_length", max_length=128)
    fp32_path = out_dir / "phobert_fp32.onnx"
    int8_path = out_dir / "phobert_int8.onnx"
    torch.onnx.export(
        model,
        (dummy["input_ids"], dummy["attention_mask"]),
        str(fp32_path),
        input_names=["input_ids", "attention_mask"],
        output_names=["logits"],
        dynamic_axes={"input_ids": {0: "batch", 1: "seq"}, "attention_mask": {0: "batch", 1: "seq"}, "logits": {0: "batch"}},
        opset_version=14,
    )
    from onnxruntime.quantization import QuantType, quantize_dynamic

    quantize_dynamic(str(fp32_path), str(int8_path), weight_type=QuantType.QInt8)
    print(f"[OK] Exported fallback ONNX INT8 model to {int8_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
