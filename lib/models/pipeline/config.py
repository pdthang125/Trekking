"""Shared configuration constants for the Trekking First-Aid AI pipeline.

All algorithmic constants here MUST remain 1:1 synchronized with the Dart
inference engine in `lib/models/src/`.
"""

from pathlib import Path

MODELS_ROOT = Path(__file__).resolve().parent.parent
DATA_DIR = MODELS_ROOT / "data"
BUILD_DIR = MODELS_ROOT / "build_assets"
PIPELINE_DIR = MODELS_ROOT / "pipeline"

DISEASES_PATH = DATA_DIR / "diseases.json"
SYMPTOMS_PATH = DATA_DIR / "symptoms.json"
MATRIX_PATH = DATA_DIR / "matrix.csv"
FIRST_AID_PATH = DATA_DIR / "first_aid.json"
DEV_TEXT_PATH = DATA_DIR / "dev_text.jsonl"
TEST_TEXT_PATH = DATA_DIR / "test_text.jsonl"
TEST_RANK_PATH = DATA_DIR / "test_rank.jsonl"
TUNED_CONFIG_PATH = PIPELINE_DIR / "tuned_config.json"

# Matrix frequency mapping (Spec Section 3.1)
FREQUENCY_WEIGHTS = {
    "very_common": 0.85,
    "common": 0.60,
    "occasional": 0.30,
    "rare": 0.10,
}

# Log-Odds + Context Gate ranking parameters (Spec Section 4.2)
SMOOTHING_EPSILON = 0.02
DANGER_BETA = 0.50
DANGER_MIN_MATCHES = 2
CONTEXT_PENALTY = 5.0
MIN_LLR_THRESHOLD = 1.50
TOP_K_DISEASES = 5

# 3-Tier Symptom Extractor parameters (Spec Section 4.1)
TFIDF_NGRAM_MIN = 3
TFIDF_NGRAM_MAX = 5
TFIDF_MAX_FEATURES = 12000
TFIDF_MIN_DF = 1
TFIDF_SUBLINEAR_TF = True

DEFAULT_THETA_TFIDF = 0.42
DEFAULT_THETA_EMB = 0.80
MAX_MATCHES_PER_CLAUSE = 2
TOP_SCORE_MARGIN = 0.05

# Semantic Embedding model (Spec Section 4.1)
E5_MODEL_ID = "intfloat/multilingual-e5-small"
E5_MAX_SEQ_LENGTH = 128
E5_EMBEDDING_DIM = 384

# Binary asset filenames
TFIDF_BIN_NAME = "tfidf_index.bin"
EMB_F32_BIN_NAME = "symptom_embeddings_f32.bin"
EMB_INT8_BIN_NAME = "symptom_embeddings_int8.bin"
SP_VOCAB_JSON_NAME = "sp_vocab.json"
ONNX_INT8_NAME = "e5_small_int8.onnx"
PARITY_CASES_NAME = "parity_test_cases.json"
