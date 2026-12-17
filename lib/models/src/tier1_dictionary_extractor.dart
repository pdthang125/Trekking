import 'models.dart';
import 'text_preprocessor.dart';

class _TermPattern {
  const _TermPattern({
    required this.symptomId,
    required this.termLength,
    required this.normPattern,
    required this.asciiPattern,
  });

  final String symptomId;
  final int termLength;
  final RegExp normPattern;
  final RegExp asciiPattern;
}

class _ExtraRegexRule {
  const _ExtraRegexRule({
    required this.symptomId,
    required this.normPattern,
    required this.asciiPattern,
    required this.occupiesSpan,
  });

  final String symptomId;
  final RegExp normPattern;
  final RegExp asciiPattern;
  final bool occupiesSpan;
}

/// Tier 1 Dictionary & Regex symptom extractor.
///
/// Performs longest non-overlapping word-boundary matching against both
/// accented normalized text and accent-stripped text (score = 1.0).
class Tier1DictionaryExtractor {
  Tier1DictionaryExtractor(List<Symptom> symptoms)
      : _patterns = _compilePatterns(symptoms);

  final List<_TermPattern> _patterns;

  static final List<_ExtraRegexRule> _extraRegexes = [
    _ExtraRegexRule(
      symptomId: 'ctx_hot_sun',
      normPattern: RegExp(r'\bdưới nắng\b', unicode: true),
      asciiPattern: RegExp(r'\bduoi nang\b', unicode: true),
      occupiesSpan: false,
    ),
    _ExtraRegexRule(
      symptomId: 'ctx_trauma_fall',
      normPattern: RegExp(r'\btrẹo (?:mắt cá|cổ) chân\b', unicode: true),
      asciiPattern: RegExp(r'\btreo (?:mat ca|co) chan\b', unicode: true),
      occupiesSpan: false,
    ),
    _ExtraRegexRule(
      symptomId: 'ctx_high_altitude',
      normPattern: RegExp(
        r'\b(?:2[5-9]\d\d|[3-8]\d\d\d)\s*(?:m|mét|met)\b',
        unicode: true,
      ),
      asciiPattern: RegExp(
        r'\b(?:2[5-9]\d\d|[3-8]\d\d\d)\s*(?:m|met)\b',
        unicode: true,
      ),
      occupiesSpan: false,
    ),
    _ExtraRegexRule(
      symptomId: 'ctx_animal_bite',
      normPattern: RegExp(
        r'\brắn\b(?:\s+\w+){0,4}\s+\b(?:cắn|mổ|đớp|táp)\b',
        unicode: true,
      ),
      asciiPattern: RegExp(
        r'\bran\b(?:\s+\w+){0,4}\s+\b(?:can|mo|dop|tap)\b',
        unicode: true,
      ),
      occupiesSpan: false,
    ),
    _ExtraRegexRule(
      symptomId: 'ctx_insect_sting',
      normPattern: RegExp(
        r'\b(?:ong|tổ ong|bọ cạp|rết|kiến)\b(?:\s+\w+){0,4}\s+\b(?:đốt|chích|cắn|kẹp)\b',
        unicode: true,
      ),
      asciiPattern: RegExp(
        r'\b(?:ong|to ong|bo cap|ret|kien)\b(?:\s+\w+){0,4}\s+\b(?:dot|chich|can|kep)\b',
        unicode: true,
      ),
      occupiesSpan: false,
    ),
    _ExtraRegexRule(
      symptomId: 'sym_attached_worm_sucker',
      normPattern: RegExp(
        r'\b(?:vắt|đỉa)\b(?:\s+\w+){0,3}\s+\b(?:bám|hút máu)\b',
        unicode: true,
      ),
      asciiPattern: RegExp(
        r'\b(?:vat|dia)\b(?:\s+\w+){0,3}\s+\b(?:bam|hut mau)\b',
        unicode: true,
      ),
      occupiesSpan: false,
    ),
    _ExtraRegexRule(
      symptomId: 'sym_attached_tick',
      normPattern: RegExp(
        r'\b(?:con\s+)?ve(?:\s+\w+){0,3}\s+\bbám\b',
        unicode: true,
      ),
      asciiPattern: RegExp(
        r'\b(?:con\s+)?ve(?:\s+\w+){0,3}\s+\bbam\b',
        unicode: true,
      ),
      occupiesSpan: false,
    ),
    _ExtraRegexRule(
      symptomId: 'sym_headache',
      normPattern: RegExp(
        r'\bđầu\b(?:\s+\w+){0,2}\s+\b(?:đau|nhức)\b',
        unicode: true,
      ),
      asciiPattern: RegExp(
        r'\bdau\b(?:\s+\w+){0,2}\s+\b(?:dau|nhuc)\b',
        unicode: true,
      ),
      occupiesSpan: true,
    ),
    _ExtraRegexRule(
      symptomId: 'sym_bloody_mucus_stool',
      normPattern: RegExp(
        r'\b(?:phân\b(?:\s+\w+){0,4}\s+\b(?:có\s+máu|máu\s+nhầy|nhầy\s+máu|lẫn\s+máu)|máu\s+trong\s+phân)\b',
        unicode: true,
      ),
      asciiPattern: RegExp(
        r'\b(?:phan\b(?:\s+\w+){0,4}\s+\b(?:co\s+mau|mau\s+nhay|nhay\s+mau|lan\s+mau)|mau\s+trong\s+phan)\b',
        unicode: true,
      ),
      occupiesSpan: true,
    ),
    _ExtraRegexRule(
      symptomId: 'sym_burn_blister_redness',
      normPattern: RegExp(
        r'\b(?:da\s+)?đỏ\s+rát\s+phồng\s+rộp\b|\bphồng\s+rộp\s+đỏ\s+rát\b',
        unicode: true,
      ),
      asciiPattern: RegExp(
        r'\b(?:da\s+)?do\s+rat\s+phong\s+rop\b|\bphong\s+rop\s+do\s+rat\b',
        unicode: true,
      ),
      occupiesSpan: true,
    ),
  ];

  static List<_TermPattern> _compilePatterns(List<Symptom> symptoms) {
    final entries = <({String id, String norm, String ascii})>[];
    for (final s in symptoms) {
      final nameParts = s.name
          .split('/')
          .map((p) => p.trim())
          .where((p) => p.length >= 4 && !p.contains('('));
      final terms = <String>[...nameParts, ...s.synonyms];
      for (final term in terms) {
        final normTerm = TextPreprocessor.cleanForMatching(
          TextPreprocessor.normalizeText(term, expandAbbrev: false),
        );
        if (normTerm.length < 3) continue;
        final asciiTerm = TextPreprocessor.stripVietnameseDiacritics(normTerm);
        entries.add((id: s.id, norm: normTerm, ascii: asciiTerm));
      }
    }

    // Sort longest first so specific multi-word phrases suppress shorter substrings
    entries.sort((a, b) => b.norm.length.compareTo(a.norm.length));

    return entries.map((e) {
      final normEsc = RegExp.escape(e.norm);
      final ascEsc = RegExp.escape(e.ascii);
      return _TermPattern(
        symptomId: e.id,
        termLength: e.norm.length,
        normPattern: RegExp('(?<![\\p{L}\\p{N}_])$normEsc(?![\\p{L}\\p{N}_])', unicode: true),
        asciiPattern: RegExp('(?<![\\p{L}\\p{N}_])$ascEsc(?![\\p{L}\\p{N}_])', unicode: true),
      );
    }).toList(growable: false);
  }

  static bool _overlaps(int start, int end, List<(int, int)> occupied) {
    for (final span in occupied) {
      if (start < span.$2 && end > span.$1) {
        return true;
      }
    }
    return false;
  }

  /// Returns `(symptomId, score)` matches for [clause], or empty if none.
  List<({String symptomId, double score})> match(PreprocessedClause clause) {
    final isPureAscii = clause.normalizedText == clause.noDiacriticsText;
    final occupiedNorm = <(int, int)>[];
    final occupiedAscii = <(int, int)>[];
    final matched = <String, int>{};

    for (final rule in _extraRegexes) {
      final m = rule.normPattern.firstMatch(clause.normalizedText);
      if (m != null) {
        final prev = matched[rule.symptomId] ?? 0;
        final len = m.end - m.start;
        if (len > prev) matched[rule.symptomId] = len;
        if (rule.occupiesSpan) {
          occupiedNorm.add((m.start, m.end));
          occupiedAscii.add((m.start, m.end));
        }
      } else if (isPureAscii) {
        final m2 = rule.asciiPattern.firstMatch(clause.noDiacriticsText);
        if (m2 != null) {
          final prev = matched[rule.symptomId] ?? 0;
          final len = m2.end - m2.start;
          if (len > prev) matched[rule.symptomId] = len;
          if (rule.occupiesSpan) {
            occupiedAscii.add((m2.start, m2.end));
          }
        }
      }
    }

    for (final pat in _patterns) {
      final mNorm = pat.normPattern.firstMatch(clause.normalizedText);
      if (mNorm != null) {
        if (!_overlaps(mNorm.start, mNorm.end, occupiedNorm)) {
          occupiedNorm.add((mNorm.start, mNorm.end));
          occupiedAscii.add((mNorm.start, mNorm.end));
          final prev = matched[pat.symptomId] ?? 0;
          if (pat.termLength > prev) matched[pat.symptomId] = pat.termLength;
        }
        continue;
      }

      if (isPureAscii || pat.termLength >= 6) {
        final mAsc = pat.asciiPattern.firstMatch(clause.noDiacriticsText);
        if (mAsc != null &&
            !_overlaps(mAsc.start, mAsc.end, occupiedAscii)) {
          occupiedAscii.add((mAsc.start, mAsc.end));
          final prev = matched[pat.symptomId] ?? 0;
          if (pat.termLength > prev) matched[pat.symptomId] = pat.termLength;
        }
      }
    }

    if (matched.isEmpty) return const [];
    final ordered = matched.entries.toList(growable: false)
      ..sort((a, b) => b.value.compareTo(a.value));
    return ordered
        .map((e) => (symptomId: e.key, score: 1.0))
        .toList(growable: false);
  }
}
