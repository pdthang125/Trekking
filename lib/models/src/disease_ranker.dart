import 'dart:math' as math;

import 'models.dart';

/// Pure-Dart Log-Odds + Context Gate disease ranker (Spec Section 4.2).
///
/// Computes:
/// `Score(D) = log P(D) + sum_{s in S+} log(P(s|D) / eps)`
/// `         + sum_{s in S-} log((1 - P(s|D)) / (1 - eps))`
/// `         + beta_danger * I(D) - P_context(D)`
///
/// Mirrors `pipeline/extractor_and_ranker.py` (`DiseaseRanker`) 1:1.
class DiseaseRanker {
  DiseaseRanker({
    required List<Disease> diseases,
    required Map<String, Map<String, double>> matrix,
    Map<String, FirstAidGuide> guidesByDiseaseId = const {},
    this.smoothingEpsilon = 0.02,
    this.dangerBeta = 0.50,
    this.dangerMinMatches = 2,
    this.contextPenalty = 5.0,
    this.minLlrThreshold = 1.50,
    this.topK = 5,
  })  : _diseases = diseases,
        _matrix = matrix,
        _guidesByDiseaseId = guidesByDiseaseId,
        _logPrior = math.log(1.0 / math.max(diseases.length, 1));

  /// Parses `matrix.csv` contents (`disease_id,symptom_id,frequency_level`).
  static Map<String, Map<String, double>> parseMatrixCsv(String csvText) {
    final matrix = <String, Map<String, double>>{};
    final lines = csvText.split(RegExp(r'\r?\n'));
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.isEmpty) continue;
      if (i == 0 && line.startsWith('disease_id')) continue;
      final parts = line.split(',');
      if (parts.length < 3) continue;
      final diseaseId = parts[0].trim();
      final symptomId = parts[1].trim();
      final freq = FrequencyLevel.fromCsv(parts[2].trim());
      matrix.putIfAbsent(diseaseId, () => <String, double>{})[symptomId] =
          freq.probability;
    }
    return matrix;
  }

  final List<Disease> _diseases;
  final Map<String, Map<String, double>> _matrix;
  final Map<String, FirstAidGuide> _guidesByDiseaseId;
  final double _logPrior;

  final double smoothingEpsilon;
  final double dangerBeta;
  final int dangerMinMatches;
  final double contextPenalty;
  final double minLlrThreshold;
  final int topK;

  /// Ranks diseases using only confirmed present ([presentIds]) and confirmed
  /// absent ([negatedIds]) symptoms (open-world assumption).
  RankingResponse rank({
    required Iterable<String> presentIds,
    required Iterable<String> negatedIds,
    bool applyMinThreshold = true,
  }) {
    final presentSet = presentIds.toSet();
    final negatedSet = negatedIds.toSet().difference(presentSet);

    if (presentSet.isEmpty) {
      return const RankingResponse(
        rankedDiseases: [],
        insufficientInformation: true,
        noticeMessage:
            'Chưa có triệu chứng dương tính nào được xác nhận. Vui lòng mô tả rõ hơn hoặc chọn thêm triệu chứng từ danh mục.',
      );
    }

    final candidates = <RankedDisease>[];
    final eps = smoothingEpsilon;

    for (final disease in _diseases) {
      final dWeights = _matrix[disease.id] ?? const <String, double>{};
      var llr = 0.0;
      final matchedPresent = <String>[];
      final matchedNegated = <String>[];

      for (final sid in presentSet) {
        final pSd = dWeights[sid] ?? eps;
        if (dWeights.containsKey(sid)) {
          matchedPresent.add(sid);
        }
        llr += math.log(pSd / eps);
      }

      for (final sid in negatedSet) {
        final pSd = dWeights[sid] ?? eps;
        if (dWeights.containsKey(sid)) {
          matchedNegated.add(sid);
        }
        llr += math.log((1.0 - pSd) / (1.0 - eps));
      }

      if (disease.isDangerous && matchedPresent.length >= dangerMinMatches) {
        llr += dangerBeta;
      }

      final missingContexts = <String>[];
      if (disease.requiredContexts.isNotEmpty) {
        final hasContext =
            disease.requiredContexts.any((ctx) => presentSet.contains(ctx));
        if (!hasContext) {
          missingContexts.addAll(disease.requiredContexts);
          llr -= contextPenalty;
        }
      }

      final totalScore = _logPrior + llr;
      // Incidental matches alone can otherwise trigger unrelated emergency cards.
      final hasCoreMatch = matchedPresent.any(
          (id) => dWeights[id] == FrequencyLevel.veryCommon.probability);
      if (applyMinThreshold &&
          (missingContexts.isNotEmpty ||
              !hasCoreMatch ||
              llr < minLlrThreshold)) {
        continue;
      }

      candidates.add(
        RankedDisease(
          disease: disease,
          internalScore: totalScore,
          llrScore: llr,
          matchedPresentIds: matchedPresent,
          matchedNegatedIds: matchedNegated,
          missingRequiredContexts: missingContexts,
          guide: _guidesByDiseaseId[disease.id],
        ),
      );
    }

    candidates.sort((a, b) {
      final scoreCmp = b.internalScore.compareTo(a.internalScore);
      if (scoreCmp != 0) return scoreCmp;
      final matchCmp =
          b.matchedPresentIds.length.compareTo(a.matchedPresentIds.length);
      if (matchCmp != 0) return matchCmp;
      final dangerA = a.disease.isDangerous ? 1 : 0;
      final dangerB = b.disease.isDangerous ? 1 : 0;
      return dangerB.compareTo(dangerA);
    });

    final topResults = candidates.take(topK).toList(growable: false);
    if (topResults.isEmpty) {
      return const RankingResponse(
        rankedDiseases: [],
        insufficientInformation: true,
        noticeMessage:
            'Chưa đủ thông tin để gợi ý phù hợp. Bạn hãy mô tả thêm biểu hiện, bối cảnh xảy ra sự cố hoặc theo dõi sát diễn biến.',
      );
    }

    return RankingResponse(
      rankedDiseases: topResults,
      insufficientInformation: false,
    );
  }
}
