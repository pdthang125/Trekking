import 'dart:collection';

/// Frequency tier values from `matrix.csv`.
enum FrequencyLevel {
  veryCommon(0.85),
  common(0.60),
  occasional(0.30),
  rare(0.10);

  const FrequencyLevel(this.probability);

  /// Clinical conditional probability P(s | D) specified in Spec Section 3.1.
  final double probability;

  /// Parses the string value from `matrix.csv`.
  static FrequencyLevel fromCsv(String value) {
    switch (value.trim()) {
      case 'very_common':
        return FrequencyLevel.veryCommon;
      case 'common':
        return FrequencyLevel.common;
      case 'occasional':
        return FrequencyLevel.occasional;
      case 'rare':
        return FrequencyLevel.rare;
      default:
        throw ArgumentError('Unknown frequency_level: $value');
    }
  }
}

/// Extraction tier that matched a symptom in a clause.
enum ExtractionTier {
  dictionary(1),
  tfidf(2),
  embedding(3),
  manual(0);

  const ExtractionTier(this.tierNumber);
  final int tierNumber;
}

/// A symptom or context feature loaded from `symptoms.json`.
class Symptom {
  const Symptom({
    required this.id,
    required this.name,
    required this.group,
    required this.isContext,
    required this.synonyms,
    required this.phrases,
  });

  factory Symptom.fromJson(Map<String, dynamic> json) {
    return Symptom(
      id: json['id'] as String,
      name: json['name'] as String,
      group: json['group'] as String,
      isContext: json['is_context'] as bool? ?? false,
      synonyms: (json['synonyms'] as List<dynamic>? ?? const [])
          .map((e) => e as String)
          .toList(growable: false),
      phrases: (json['phrases'] as List<dynamic>? ?? const [])
          .map((e) => e as String)
          .toList(growable: false),
    );
  }

  final String id;
  final String name;
  final String group;
  final bool isContext;
  final List<String> synonyms;
  final List<String> phrases;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'group': group,
        'is_context': isContext,
        'synonyms': synonyms,
        'phrases': phrases,
      };
}

/// A disease or injury entry loaded from `diseases.json`.
class Disease {
  const Disease({
    required this.id,
    required this.name,
    required this.category,
    required this.shortDesc,
    required this.isDangerous,
    required this.requiredContexts,
  });

  factory Disease.fromJson(Map<String, dynamic> json) {
    return Disease(
      id: json['id'] as String,
      name: json['name'] as String,
      category: json['category'] as String,
      shortDesc: json['short_desc'] as String,
      isDangerous: json['is_dangerous'] as bool? ?? false,
      requiredContexts:
          (json['required_contexts'] as List<dynamic>? ?? const [])
              .map((e) => e as String)
              .toList(growable: false),
    );
  }

  final String id;
  final String name;
  final String category;
  final String shortDesc;
  final bool isDangerous;
  final List<String> requiredContexts;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'short_desc': shortDesc,
        'is_dangerous': isDangerous,
        'required_contexts': requiredContexts,
      };
}

/// Static vetted first-aid guide loaded from `first_aid.json`.
class FirstAidGuide {
  const FirstAidGuide({
    required this.diseaseId,
    required this.emergencyNote,
    required this.steps,
    required this.doNot,
    required this.whenToEvacuate,
    required this.sources,
    required this.reviewer,
  });

  factory FirstAidGuide.fromJson(Map<String, dynamic> json) {
    return FirstAidGuide(
      diseaseId: json['disease_id'] as String,
      emergencyNote: json['emergency_note'] as String? ?? '',
      steps: (json['steps'] as List<dynamic>? ?? const [])
          .map((e) => e as String)
          .toList(growable: false),
      doNot: (json['do_not'] as List<dynamic>? ?? const [])
          .map((e) => e as String)
          .toList(growable: false),
      whenToEvacuate:
          (json['when_to_evacuate'] as List<dynamic>? ?? const [])
              .map((e) => e as String)
              .toList(growable: false),
      sources: (json['sources'] as List<dynamic>? ?? const [])
          .map((e) => e as String)
          .toList(growable: false),
      reviewer: json['reviewer'] as String? ?? '',
    );
  }

  final String diseaseId;
  final String emergencyNote;
  final List<String> steps;
  final List<String> doNot;
  final List<String> whenToEvacuate;
  final List<String> sources;
  final String reviewer;

  bool get hasEmergencyBanner => emergencyNote.trim().isNotEmpty;

  Map<String, dynamic> toJson() => {
        'disease_id': diseaseId,
        'emergency_note': emergencyNote,
        'steps': steps,
        'do_not': doNot,
        'when_to_evacuate': whenToEvacuate,
        'sources': sources,
        'reviewer': reviewer,
      };
}

/// A segmented clause tagged with normalized forms and local negation status.
class PreprocessedClause {
  const PreprocessedClause({
    required this.rawText,
    required this.normalizedText,
    required this.noDiacriticsText,
    required this.isNegated,
  });

  final String rawText;
  final String normalizedText;
  final String noDiacriticsText;
  final bool isNegated;
}

/// Candidate symptom chip returned by the 3-tier extractor for user confirmation.
class ExtractedSymptom {
  const ExtractedSymptom({
    required this.symptomId,
    required this.name,
    required this.group,
    required this.isContext,
    required this.score,
    required this.isNegated,
    required this.tier,
    required this.matchedClause,
  });

  final String symptomId;
  final String name;
  final String group;
  final bool isContext;
  final double score;
  final bool isNegated;
  final ExtractionTier tier;
  final String matchedClause;

  ExtractedSymptom copyWith({
    bool? isNegated,
    double? score,
    ExtractionTier? tier,
    String? matchedClause,
  }) {
    return ExtractedSymptom(
      symptomId: symptomId,
      name: name,
      group: group,
      isContext: isContext,
      score: score ?? this.score,
      isNegated: isNegated ?? this.isNegated,
      tier: tier ?? this.tier,
      matchedClause: matchedClause ?? this.matchedClause,
    );
  }
}

/// Ranked disease suggestion without percentage probabilities (Spec Section 1).
class RankedDisease {
  const RankedDisease({
    required this.disease,
    required this.internalScore,
    required this.llrScore,
    required this.matchedPresentIds,
    required this.matchedNegatedIds,
    required this.missingRequiredContexts,
    this.guide,
  });

  final Disease disease;

  /// Internal Log-Odds score used strictly for sorting; MUST NOT be displayed
  /// as a percentage probability in UI (Spec Section 1).
  final double internalScore;

  /// Net log-likelihood ratio excluding constant prior log P(D).
  final double llrScore;

  final List<String> matchedPresentIds;
  final List<String> matchedNegatedIds;
  final List<String> missingRequiredContexts;
  final FirstAidGuide? guide;
}

/// Result of Step 1-3 extraction before user Chip UI confirmation.
class ExtractionResponse {
  const ExtractionResponse({
    required this.clauses,
    required this.extractedSymptoms,
    required this.needsManualQuickSelect,
    this.noticeMessage,
  });

  final List<PreprocessedClause> clauses;
  final List<ExtractedSymptom> extractedSymptoms;

  /// True when zero symptoms could be extracted (Spec Section 2 exception 1).
  final bool needsManualQuickSelect;
  final String? noticeMessage;
}

/// Result of Step 5 disease ranking after user Chip UI confirmation.
class RankingResponse {
  const RankingResponse({
    required this.rankedDiseases,
    required this.insufficientInformation,
    this.noticeMessage,
  });

  final List<RankedDisease> rankedDiseases;

  /// True when no disease exceeds the minimum score threshold (Spec Section 2 exception 2).
  final bool insufficientInformation;
  final String? noticeMessage;
}

/// Symptoms grouped for the quick-select catalog fallback UI.
class QuickSelectCatalog {
  QuickSelectCatalog(Map<String, List<Symptom>> groups)
      : groups = UnmodifiableMapView(groups);

  final Map<String, List<Symptom>> groups;
}
