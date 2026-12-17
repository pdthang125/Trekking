import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'models.dart';
import 'sentencepiece_tokenizer.dart';
import 'tier2_tfidf_extractor.dart';

/// Runtime-agnostic interface for ONNX sentence embedding execution.
///
/// Decouples the pure-Dart engine from `package:onnxruntime` so tests can run
/// in pure Dart and the Flutter app can plug in an XNNPACK-enabled ONNX session
/// inside a background `Isolate` (Spec Section 5).
abstract interface class EmbeddingInferenceSession {
  /// Encodes tokenized inputs into an L2-normalized embedding vector of length `dim`.
  Future<Float32List> runEmbedding(TokenizedSequence tokens);

  /// Releases native session resources.
  Future<void> close();
}

/// Precomputed phrase embedding store loaded from `symptom_embeddings_int8.bin`
/// (`EMB8`) or `symptom_embeddings_f32.bin` (`EMBF`).
class PrecomputedPassageEmbeddings {
  PrecomputedPassageEmbeddings._({
    required this.numPhrases,
    required this.dim,
    required Uint16List phraseToSymptomIndex,
    required List<String> symptomIds,
    Float32List? floatVectors,
    Int8List? int8Vectors,
    Float32List? int8Scales,
  })  : _phraseToSymptomIndex = phraseToSymptomIndex,
        _symptomIds = symptomIds,
        _floatVectors = floatVectors,
        _int8Vectors = int8Vectors,
        _int8Scales = int8Scales;

  final int numPhrases;
  final int dim;
  final Uint16List _phraseToSymptomIndex;
  final List<String> _symptomIds;
  final Float32List? _floatVectors;
  final Int8List? _int8Vectors;
  final Float32List? _int8Scales;

  /// Loads `symptom_embeddings_int8.bin` (`EMB8`) or `symptom_embeddings_f32.bin` (`EMBF`).
  factory PrecomputedPassageEmbeddings.fromBytes(
    Uint8List bytes,
    List<String> symptomIds,
  ) {
    final bd = ByteData.sublistView(bytes);
    final magic = ascii.decode(bytes.sublist(0, 4));
    var offset = 4;

    final version = bd.getUint32(offset, Endian.little);
    offset += 4;
    if (version != 1) {
      throw FormatException('Unsupported embedding binary version: $version');
    }

    final numPhrases = bd.getUint32(offset, Endian.little);
    offset += 4;
    final dim = bd.getUint32(offset, Endian.little);
    offset += 4;

    final p2s = Uint16List(numPhrases);
    for (var i = 0; i < numPhrases; i++) {
      p2s[i] = bd.getUint16(offset, Endian.little);
      offset += 2;
    }

    if (magic == 'EMBF') {
      final total = numPhrases * dim;
      final floats = Float32List(total);
      for (var i = 0; i < total; i++) {
        floats[i] = bd.getFloat32(offset, Endian.little);
        offset += 4;
      }
      return PrecomputedPassageEmbeddings._(
        numPhrases: numPhrases,
        dim: dim,
        phraseToSymptomIndex: p2s,
        symptomIds: symptomIds,
        floatVectors: floats,
      );
    } else if (magic == 'EMB8') {
      final scales = Float32List(numPhrases);
      for (var i = 0; i < numPhrases; i++) {
        scales[i] = bd.getFloat32(offset, Endian.little);
        offset += 4;
      }
      final total = numPhrases * dim;
      final qVecs = Int8List(total);
      for (var i = 0; i < total; i++) {
        qVecs[i] = bd.getInt8(offset);
        offset += 1;
      }
      return PrecomputedPassageEmbeddings._(
        numPhrases: numPhrases,
        dim: dim,
        phraseToSymptomIndex: p2s,
        symptomIds: symptomIds,
        int8Vectors: qVecs,
        int8Scales: scales,
      );
    } else {
      throw FormatException('Invalid embedding binary magic header: $magic');
    }
  }

  /// Computes max cosine similarity per symptom ID against a normalized [queryVec].
  Map<String, double> scoreQueryEmbedding(Float32List queryVec) {
    if (queryVec.length != dim) {
      throw ArgumentError(
        'Query embedding dim ${queryVec.length} does not match index dim $dim',
      );
    }

    final normalizedQuery = _l2Normalize(queryVec);
    final bestPerSymptom = <String, double>{};

    if (_floatVectors != null) {
      final vecs = _floatVectors;
      for (var p = 0; p < numPhrases; p++) {
        final base = p * dim;
        var dot = 0.0;
        for (var d = 0; d < dim; d++) {
          dot += vecs[base + d] * normalizedQuery[d];
        }
        final sid = _symptomIds[_phraseToSymptomIndex[p]];
        final prev = bestPerSymptom[sid];
        if (prev == null || dot > prev) {
          bestPerSymptom[sid] = dot;
        }
      }
    } else {
      final qVecs = _int8Vectors!;
      final scales = _int8Scales!;
      for (var p = 0; p < numPhrases; p++) {
        final base = p * dim;
        var rawDot = 0.0;
        for (var d = 0; d < dim; d++) {
          rawDot += qVecs[base + d] * normalizedQuery[d];
        }
        final dot = rawDot * scales[p];
        final sid = _symptomIds[_phraseToSymptomIndex[p]];
        final prev = bestPerSymptom[sid];
        if (prev == null || dot > prev) {
          bestPerSymptom[sid] = dot;
        }
      }
    }

    return bestPerSymptom;
  }

  static Float32List _l2Normalize(Float32List v) {
    var sumSq = 0.0;
    for (var i = 0; i < v.length; i++) {
      sumSq += v[i] * v[i];
    }
    if (sumSq <= 0.0) return v;
    final norm = math.sqrt(sumSq);
    if ((norm - 1.0).abs() < 1e-5) return v;
    final out = Float32List(v.length);
    final inv = 1.0 / norm;
    for (var i = 0; i < v.length; i++) {
      out[i] = v[i] * inv;
    }
    return out;
  }
}

/// Tier 3 semantic embedding extractor backed by `intfloat/multilingual-e5-small`.
class Tier3EmbeddingExtractor {
  Tier3EmbeddingExtractor({
    required SentencePieceTokenizer tokenizer,
    required EmbeddingInferenceSession session,
    required PrecomputedPassageEmbeddings passageEmbeddings,
  })  : _tokenizer = tokenizer,
        _session = session,
        _passageEmbeddings = passageEmbeddings;

  final SentencePieceTokenizer _tokenizer;
  final EmbeddingInferenceSession _session;
  final PrecomputedPassageEmbeddings _passageEmbeddings;

  /// Encodes `"query: <normalized_clause>"` and returns cosine similarity per symptom.
  Future<Map<String, double>> scoreClause(PreprocessedClause clause) async {
    if (!Tier2TfidfExtractor.hasMeaningfulContent(clause)) {
      return const {};
    }
    final tokens = _tokenizer.encode('query: ${clause.normalizedText}');
    final queryEmb = await _session.runEmbedding(tokens);
    return _passageEmbeddings.scoreQueryEmbedding(queryEmb);
  }

  Future<void> dispose() => _session.close();
}
