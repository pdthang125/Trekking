/// Offline Vietnamese First-Aid Symptom Extraction & Disease Ranking Engine.
///
/// Implements Spec v2.0:
/// - Step 1: Vietnamese NFC preprocessing, abbreviation expansion, clause splitting
/// - Step 2: Local clause-scoped negation tagging
/// - Step 3: 3-tier hybrid extraction (Dictionary/Regex -> TF-IDF -> E5 INT8 ONNX)
/// - Step 4: Chip UI confirmation & quick-select catalog contracts
/// - Step 5: Log-Odds + Context Gate Top-5 ranking
/// - Step 6: Static vetted first-aid guide lookup
library first_aid_models;

export 'src/disease_ranker.dart';
export 'src/first_aid_engine.dart';
export 'src/first_aid_isolate_worker.dart';
export 'src/hybrid_symptom_extractor.dart';
export 'src/models.dart';
export 'src/negation_detector.dart';
export 'src/sentencepiece_tokenizer.dart';
export 'src/text_preprocessor.dart';
export 'src/tier1_dictionary_extractor.dart';
export 'src/tier2_tfidf_extractor.dart';
export 'src/tier3_embedding_extractor.dart';
