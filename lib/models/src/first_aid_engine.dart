import 'dart:convert';
import 'dart:typed_data';

import 'disease_ranker.dart';
import 'hybrid_symptom_extractor.dart';
import 'models.dart';
import 'sentencepiece_tokenizer.dart';
import 'tier1_dictionary_extractor.dart';
import 'tier2_tfidf_extractor.dart';
import 'tier3_embedding_extractor.dart';

/// Bundle of serialized offline assets passed into [FirstAidEngine.create].
///
/// Can be loaded from Flutter `rootBundle` (`AssetBundle`) or `dart:io` files
/// in tests / background `Isolate`s without coupling core logic to Flutter UI.
class FirstAidAssetBundle {
  const FirstAidAssetBundle({
    required this.diseasesJson,
    required this.symptomsJson,
    required this.matrixCsv,
    required this.firstAidJson,
    this.tfidfIndexBytes,
    this.manifestJson,
    this.spVocabJson,
    this.passageEmbeddingsBytes,
    this.embeddingSession,
  });

  final String diseasesJson;
  final String symptomsJson;
  final String matrixCsv;
  final String firstAidJson;
  final Uint8List? tfidfIndexBytes;
  final String? manifestJson;
  final String? spVocabJson;
  final Uint8List? passageEmbeddingsBytes;
  final EmbeddingInferenceSession? embeddingSession;
}

/// Complete offline first-aid symptom extraction, confirmation, disease ranking,
/// and static guide retrieval engine.
class FirstAidEngine {
  FirstAidEngine._({
    required List<Symptom> symptoms,
    required Map<String, Symptom> symptomsById,
    required Map<String, Disease> diseasesById,
    required Map<String, FirstAidGuide> guidesByDiseaseId,
    required HybridSymptomExtractor extractor,
    required DiseaseRanker ranker,
  })  : _symptoms = symptoms,
        _symptomsById = symptomsById,
        _diseasesById = diseasesById,
        _guidesByDiseaseId = guidesByDiseaseId,
        _extractor = extractor,
        _ranker = ranker;

  final List<Symptom> _symptoms;
  final Map<String, Symptom> _symptomsById;
  final Map<String, Disease> _diseasesById;
  final Map<String, FirstAidGuide> _guidesByDiseaseId;
  final HybridSymptomExtractor _extractor;
  final DiseaseRanker _ranker;
  Tier3EmbeddingExtractor? _tier3Ref;

  static const List<String> _catalogGroupOrder = [
    'Chấn thương',
    'Tiêu hóa',
    'Hô hấp/Tim mạch',
    'Môi trường/Côn trùng',
    'Bối cảnh',
  ];

  /// Constructs an offline engine from preloaded [FirstAidAssetBundle].
  factory FirstAidEngine.create(FirstAidAssetBundle assets) {
    final diseasesRaw = json.decode(assets.diseasesJson) as List<dynamic>;
    final diseases = diseasesRaw
        .map((e) => Disease.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    final diseasesById = {for (final d in diseases) d.id: d};

    final symptomsRaw = json.decode(assets.symptomsJson) as List<dynamic>;
    final symptoms = symptomsRaw
        .map((e) => Symptom.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    final symptomsById = {for (final s in symptoms) s.id: s};

    final guidesRaw = json.decode(assets.firstAidJson) as List<dynamic>;
    final guides = guidesRaw
        .map((e) => FirstAidGuide.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    final guidesByDiseaseId = {for (final g in guides) g.diseaseId: g};

    final matrix = DiseaseRanker.parseMatrixCsv(assets.matrixCsv);

    var thetaTfidf = 0.50;
    var thetaEmb = 0.80;
    var symptomIdOrder = symptoms.map((s) => s.id).toList(growable: false);
    var smoothingEps = 0.02;
    var dangerBeta = 0.50;
    var dangerMinMatches = 2;
    var contextPenalty = 5.0;
    var minLlrThreshold = 1.50;
    var topK = 5;

    if (assets.manifestJson != null) {
      final manifest =
          json.decode(assets.manifestJson!) as Map<String, dynamic>;
      final ids = manifest['symptom_ids'] as List<dynamic>?;
      if (ids != null) {
        symptomIdOrder = ids.map((e) => e as String).toList(growable: false);
      }
      final tuned = manifest['tuned_config'] as Map<String, dynamic>?;
      if (tuned != null) {
        thetaTfidf = (tuned['theta_tfidf'] as num?)?.toDouble() ?? thetaTfidf;
        thetaEmb = (tuned['theta_emb'] as num?)?.toDouble() ?? thetaEmb;
      }
      final rankParams = manifest['ranking_params'] as Map<String, dynamic>?;
      if (rankParams != null) {
        smoothingEps =
            (rankParams['smoothing_epsilon'] as num?)?.toDouble() ??
                smoothingEps;
        dangerBeta =
            (rankParams['danger_beta'] as num?)?.toDouble() ?? dangerBeta;
        dangerMinMatches =
            (rankParams['danger_min_matches'] as num?)?.toInt() ??
                dangerMinMatches;
        contextPenalty =
            (rankParams['context_penalty'] as num?)?.toDouble() ??
                contextPenalty;
        minLlrThreshold =
            (rankParams['min_llr_threshold'] as num?)?.toDouble() ??
                minLlrThreshold;
        topK = (rankParams['top_k'] as num?)?.toInt() ?? topK;
      }
    }

    final tier1 = Tier1DictionaryExtractor(symptoms);
    final tier2 = assets.tfidfIndexBytes != null
        ? Tier2TfidfExtractor.fromBytes(assets.tfidfIndexBytes!, symptomIdOrder)
        : null;

    Tier3EmbeddingExtractor? tier3;
    if (assets.spVocabJson != null &&
        assets.passageEmbeddingsBytes != null &&
        assets.embeddingSession != null) {
      final tokenizer = SentencePieceTokenizer.fromJsonString(assets.spVocabJson!);
      final passages = PrecomputedPassageEmbeddings.fromBytes(
        assets.passageEmbeddingsBytes!,
        symptomIdOrder,
      );
      tier3 = Tier3EmbeddingExtractor(
        tokenizer: tokenizer,
        session: assets.embeddingSession!,
        passageEmbeddings: passages,
      );
    }

    final extractor = HybridSymptomExtractor(
      symptomsById: symptomsById,
      tier1: tier1,
      tier2: tier2,
      tier3: tier3,
      thetaTfidf: thetaTfidf,
      thetaEmb: thetaEmb,
    );

    final ranker = DiseaseRanker(
      diseases: diseases,
      matrix: matrix,
      guidesByDiseaseId: guidesByDiseaseId,
      smoothingEpsilon: smoothingEps,
      dangerBeta: dangerBeta,
      dangerMinMatches: dangerMinMatches,
      contextPenalty: contextPenalty,
      minLlrThreshold: minLlrThreshold,
      topK: topK,
    );

    return FirstAidEngine._(
      symptoms: symptoms,
      symptomsById: symptomsById,
      diseasesById: diseasesById,
      guidesByDiseaseId: guidesByDiseaseId,
      extractor: extractor,
      ranker: ranker,
    ).._tier3Ref = tier3;
  }

  /// Step 1-3: Extracts candidate symptom/context chips for Chip UI review.
  Future<ExtractionResponse> extractSymptoms(String freeText) {
    return _extractor.extract(freeText);
  }

  /// Step 5: Ranks Top-5 diseases from user-confirmed present & negated IDs.
  RankingResponse rankDiseases({
    required Iterable<String> presentIds,
    required Iterable<String> negatedIds,
    bool applyMinThreshold = true,
  }) {
    return _ranker.rank(
      presentIds: presentIds,
      negatedIds: negatedIds,
      applyMinThreshold: applyMinThreshold,
    );
  }

  /// Step 6: Retrieves static first-aid guide + disease metadata by ID.
  ({Disease? disease, FirstAidGuide? guide}) getStaticGuide(String diseaseId) {
    return (
      disease: _diseasesById[diseaseId],
      guide: _guidesByDiseaseId[diseaseId],
    );
  }

  /// Looks up symptom metadata by [symptomId] (e.g. when user adds from catalog).
  Symptom? getSymptomById(String symptomId) => _symptomsById[symptomId];

  /// Returns all symptoms grouped by spec UI categories for quick selection.
  QuickSelectCatalog getQuickSelectCatalog() {
    final grouped = <String, List<Symptom>>{
      for (final g in _catalogGroupOrder) g: <Symptom>[],
    };
    for (final s in _symptoms) {
      grouped.putIfAbsent(s.group, () => <Symptom>[]).add(s);
    }
    grouped.removeWhere((_, list) => list.isEmpty);
    return QuickSelectCatalog(grouped);
  }

  /// Releases native resources (e.g. ONNX inference session).
  Future<void> dispose() async {
    await _tier3Ref?.dispose();
  }
}
