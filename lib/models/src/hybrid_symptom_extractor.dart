import 'models.dart';
import 'text_preprocessor.dart';
import 'tier1_dictionary_extractor.dart';
import 'tier2_tfidf_extractor.dart';
import 'tier3_embedding_extractor.dart';

/// Sequential 3-tier hybrid symptom extractor (Spec Section 4.1).
///
/// Runs Step 1 (Preprocessing & Clause Segmentation) -> Step 2 (Local Negation)
/// -> Step 3 (Tier 1 Dictionary/Regex -> Tier 2 TF-IDF -> Tier 3 E5 Embedding).
class HybridSymptomExtractor {
  HybridSymptomExtractor({
    required Map<String, Symptom> symptomsById,
    required Tier1DictionaryExtractor tier1,
    Tier2TfidfExtractor? tier2,
    Tier3EmbeddingExtractor? tier3,
    this.thetaTfidf = 0.50,
    this.thetaEmb = 0.80,
    this.maxMatchesPerClause = 2,
    this.topScoreMargin = 0.05,
  })  : _symptomsById = symptomsById,
        _tier1 = tier1,
        _tier2 = tier2,
        _tier3 = tier3;

  final Map<String, Symptom> _symptomsById;
  final Tier1DictionaryExtractor _tier1;
  final Tier2TfidfExtractor? _tier2;
  final Tier3EmbeddingExtractor? _tier3;
  final double thetaTfidf;
  final double thetaEmb;
  final int maxMatchesPerClause;
  final double topScoreMargin;

  List<({String symptomId, double score})> _selectTopMatches(
    Map<String, double> scoresBySymptom,
    double threshold,
  ) {
    final filtered = scoresBySymptom.entries
        .where((e) => e.value >= threshold)
        .toList(growable: false)
      ..sort((a, b) => b.value.compareTo(a.value));

    if (filtered.isEmpty) return const [];
    final top = filtered.first;
    final selected = <({String symptomId, double score})>[
      (symptomId: top.key, score: top.value),
    ];

    if (filtered.length > 1 && maxMatchesPerClause > 1) {
      final second = filtered[1];
      if ((top.value - second.value) <= topScoreMargin) {
        selected.add((symptomId: second.key, score: second.value));
      }
    }
    return selected.take(maxMatchesPerClause).toList(growable: false);
  }

  /// Extracts symptom/context chips from free-text Vietnamese [rawText].
  Future<ExtractionResponse> extract(String rawText) async {
    final clauses = TextPreprocessor.segmentAndTagClauses(rawText);
    final aggregated = <String, ExtractedSymptom>{};

    for (final clause in clauses) {
      var hits = <({String symptomId, double score, ExtractionTier tier})>[];

      final t1Hits = _tier1.match(clause);
      if (t1Hits.isNotEmpty) {
        hits = t1Hits
            .map(
              (h) => (
                symptomId: h.symptomId,
                score: h.score,
                tier: ExtractionTier.dictionary,
              ),
            )
            .toList(growable: false);
      } else if (_tier2 != null) {
        final t2Scores = _tier2.scoreClause(clause);
        final t2Hits = _selectTopMatches(t2Scores, thetaTfidf);
        if (t2Hits.isNotEmpty) {
          hits = t2Hits
              .map(
                (h) => (
                  symptomId: h.symptomId,
                  score: h.score,
                  tier: ExtractionTier.tfidf,
                ),
              )
              .toList(growable: false);
        }
      }

      if (hits.isEmpty && _tier3 != null) {
        final t3Scores = await _tier3.scoreClause(clause);
        final t3Hits = _selectTopMatches(t3Scores, thetaEmb);
        if (t3Hits.isNotEmpty) {
          hits = t3Hits
              .map(
                (h) => (
                  symptomId: h.symptomId,
                  score: h.score,
                  tier: ExtractionTier.embedding,
                ),
              )
              .toList(growable: false);
        }
      }

      for (final hit in hits) {
        final sym = _symptomsById[hit.symptomId];
        if (sym == null) continue;
        final cand = ExtractedSymptom(
          symptomId: sym.id,
          name: sym.name,
          group: sym.group,
          isContext: sym.isContext,
          score: hit.score,
          isNegated: clause.isNegated,
          tier: hit.tier,
          matchedClause: clause.rawText,
        );
        final prev = aggregated[sym.id];
        if (prev == null ||
            cand.tier.tierNumber < prev.tier.tierNumber ||
            (cand.tier == prev.tier && cand.score > prev.score)) {
          aggregated[sym.id] = cand;
        }
      }
    }

    final list = aggregated.values.toList(growable: false);
    if (list.isEmpty) {
      return ExtractionResponse(
        clauses: clauses,
        extractedSymptoms: const [],
        needsManualQuickSelect: true,
        noticeMessage:
            'Chưa nhận diện được triệu chứng rõ ràng từ mô tả. Vui lòng chọn nhanh trong danh mục theo nhóm bên dưới.',
      );
    }

    return ExtractionResponse(
      clauses: clauses,
      extractedSymptoms: list,
      needsManualQuickSelect: false,
    );
  }
}
