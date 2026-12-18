import 'models.dart';
import 'negation_detector.dart';

/// Pure-Dart Vietnamese text preprocessing, NFC normalization, abbreviation
/// expansion, and clause segmentation.
///
/// Mirrors `pipeline/text_processing.py` 1:1.
class TextPreprocessor {
  TextPreprocessor._();

  /// Unambiguous chat/shorthand expansions from Spec Section 2.
  static const Map<String, String> abbreviations = {
    'ko': 'không',
    'k': 'không',
    'kg': 'không',
    'khg': 'không',
    'khong': 'không',
    'hok': 'không',
    'hem': 'không',
    'dc': 'được',
    'đc': 'được',
    'bt': 'bình thường',
    'cx': 'cũng',
    'trc': 'trước',
    'vs': 'với',
    'dg': 'đang',
    'đg': 'đang',
    'ng': 'người',
    'nc': 'nước',
    'j': 'gì',
    'nhiu': 'nhiều',
    'nhìu': 'nhiều',
  };

  static final RegExp _punctSplitRe =
      RegExp(r'[.,;!?\n/\u2014\u2013:]+|\s+-\s+');

  static const List<String> _conjunctions = [
    'nhưng mà',
    'tuy nhiên',
    'kèm theo',
    'sau đó',
    'thêm vào đó',
    'đồng thời',
    'ngoài ra',
    'nhưng',
    'mà',
    'kèm',
    'với',
    'còn',
    'rồi',
    'xong',
    'chứ',
  ];

  static const List<String> _asciiConjunctions = [
    'nhung ma',
    'tuy nhien',
    'kem theo',
    'sau do',
    'them vao do',
    'dong thoi',
    'ngoai ra',
    'nhung',
    'ma',
    'kem',
    'voi',
    'con',
    'roi',
    'xong',
    'chu',
  ];

  static final RegExp _conjunctionRe = RegExp(
    '(?:^|\\s)(${_conjunctions.map(RegExp.escape).join('|')})(?=\\s|\$)',
    unicode: true,
  );

  static final RegExp _asciiConjunctionRe = RegExp(
    '(?:^|\\s)(${_asciiConjunctions.map(RegExp.escape).join('|')})(?=\\s|\$)',
    unicode: true,
  );

  static const Set<String> _conAdverbPrevWords = {
    'không',
    'chưa',
    'chẳng',
    'chả',
    'vẫn',
    'đang',
    'cũng',
    'vừa',
    'mới',
    'khong',
    'chua',
    'van',
    'dang',
    'cung',
    'vua',
    'moi',
  };

  static const Set<String> _voiPrepPrevWords = {
    'so',
    'chuyện',
    'ứng',
    'xúc',
    'thích',
    'quen',
    'lạ',
    'giống',
    'khác',
    'chuyen',
    'ung',
    'xuc',
    'thich',
    'la',
    'giong',
    'khac',
  };

  static final RegExp _positiveContrastRe = RegExp(
    r'\b(vẫn|nhưng|mà|chỉ|còn|đang|van|nhung|ma|chi|dang)\b',
    unicode: true,
  );

  static final RegExp _tokenAffixRe = RegExp(
    r'^([^\p{L}\p{N}_]*)([\p{L}\p{N}_]+)([^\p{L}\p{N}_]*)$',
    unicode: true,
  );

  static final RegExp _nonWordSpaceRe =
      RegExp(r'[^\p{L}\p{N}_\s]', unicode: true);
  static final RegExp _multiSpaceRe = RegExp(r'\s+');

  // NFD combining marks for Vietnamese Unicode NFC normalization
  static const int _combGrave = 0x0300;
  static const int _combAcute = 0x0301;
  static const int _combCircumflex = 0x0302;
  static const int _combTilde = 0x0303;
  static const int _combBreve = 0x0306;
  static const int _combHookAbove = 0x0309;
  static const int _combHorn = 0x031B;
  static const int _combDotBelow = 0x0323;

  static const Map<int, List<int>> _baseToToneTable = {
    // base -> [grave, acute, tilde, hook, dot]
    0x0061: [0x00E0, 0x00E1, 0x00E3, 0x1EA3, 0x1EA1], // a
    0x00E2: [0x1EA7, 0x1EA5, 0x1EAB, 0x1EA9, 0x1EAD], // â
    0x0103: [0x1EB1, 0x1EAF, 0x1EB5, 0x1EB3, 0x1EB7], // ă
    0x0065: [0x00E8, 0x00E9, 0x1EBD, 0x1EBB, 0x1EB9], // e
    0x00EA: [0x1EC1, 0x1EBF, 0x1EC5, 0x1EC3, 0x1EC7], // ê
    0x0069: [0x00EC, 0x00ED, 0x0129, 0x1EC9, 0x1ECB], // i
    0x006F: [0x00F2, 0x00F3, 0x00F5, 0x1ECF, 0x1ECD], // o
    0x00F4: [0x1ED3, 0x1ED1, 0x1ED7, 0x1ED5, 0x1ED9], // ô
    0x01A1: [0x1EDD, 0x1EDB, 0x1EE1, 0x1EDF, 0x1EE3], // ơ
    0x0075: [0x00F9, 0x00FA, 0x0169, 0x1EE7, 0x1EE5], // u
    0x01B0: [0x1EEB, 0x1EE9, 0x1EEF, 0x1EED, 0x1EF1], // ư
    0x0079: [0x1EF3, 0x00FD, 0x1EF9, 0x1EF7, 0x1EF5], // y
    // Uppercase counterparts
    0x0041: [0x00C0, 0x00C1, 0x00C3, 0x1EA2, 0x1EA0], // A
    0x00C2: [0x1EA6, 0x1EA4, 0x1EAA, 0x1EA8, 0x1EAC], // Â
    0x0102: [0x1EB0, 0x1EAE, 0x1EB4, 0x1EB2, 0x1EB6], // Ă
    0x0045: [0x00C8, 0x00C9, 0x1EBC, 0x1EBA, 0x1EB8], // E
    0x00CA: [0x1EC0, 0x1EBE, 0x1EC4, 0x1EC2, 0x1EC6], // Ê
    0x0049: [0x00CC, 0x00CD, 0x0128, 0x1EC8, 0x1ECA], // I
    0x004F: [0x00D2, 0x00D3, 0x00D5, 0x1ECE, 0x1ECC], // O
    0x00D4: [0x1ED2, 0x1ED0, 0x1ED6, 0x1ED4, 0x1ED8], // Ô
    0x01A0: [0x1EDC, 0x1EDA, 0x1EE0, 0x1EDE, 0x1EE2], // Ơ
    0x0055: [0x00D9, 0x00DA, 0x0168, 0x1EE6, 0x1EE4], // U
    0x01AF: [0x1EEA, 0x1EE8, 0x1EEE, 0x1EEC, 0x1EF0], // Ư
    0x0059: [0x1EF2, 0x00DD, 0x1EF8, 0x1EF6, 0x1EF4], // Y
  };

  static const Map<int, Map<int, int>> _shapeModifiers = {
    _combCircumflex: {
      0x0061: 0x00E2,
      0x0041: 0x00C2,
      0x0065: 0x00EA,
      0x0045: 0x00CA,
      0x006F: 0x00F4,
      0x004F: 0x00D4,
    },
    _combBreve: {
      0x0061: 0x0103,
      0x0041: 0x0102,
    },
    _combHorn: {
      0x006F: 0x01A1,
      0x004F: 0x01A0,
      0x0075: 0x01B0,
      0x0055: 0x01AF,
    },
  };

  static int? _toneIndex(int codeUnit) {
    switch (codeUnit) {
      case _combGrave:
        return 0;
      case _combAcute:
        return 1;
      case _combTilde:
        return 2;
      case _combHookAbove:
        return 3;
      case _combDotBelow:
        return 4;
      default:
        return null;
    }
  }

  /// Normalizes decomposed Vietnamese NFD combining marks into NFC precomposed
  /// characters in pure Dart without platform channels.
  static String normalizeVietnameseNfc(String input) {
    final runes = input.runes.toList(growable: false);
    final out = StringBuffer();
    var i = 0;
    while (i < runes.length) {
      var base = runes[i];
      i++;
      var toneIdx = -1;
      while (i < runes.length) {
        final next = runes[i];
        final shapeMap = _shapeModifiers[next];
        if (shapeMap != null && shapeMap.containsKey(base)) {
          base = shapeMap[base]!;
          i++;
          continue;
        }
        final t = _toneIndex(next);
        if (t != null && _baseToToneTable.containsKey(base) && toneIdx == -1) {
          toneIdx = t;
          i++;
          continue;
        }
        break;
      }
      if (toneIdx != -1) {
        out.writeCharCode(_baseToToneTable[base]![toneIdx]);
      } else {
        out.writeCharCode(base);
      }
    }
    return out.toString();
  }

  static const String _diacriticSrc =
      'àáạảãâầấậẩẫăằắặẳẵ'
      'èéẹẻẽêềếệểễ'
      'ìíịỉĩ'
      'òóọỏõôồốộổỗơờớợởỡ'
      'ùúụủũưừứựửữ'
      'ỳýỵỷỹ'
      'đ'
      'ÀÁẠẢÃÂẦẤẬẨẪĂẰẮẶẲẴ'
      'ÈÉẸẺẼÊỀẾỆỂỄ'
      'ÌÍỊỈĨ'
      'ÒÓỌỎÕÔỒỐỘỔỖƠỜỚỢỞỠ'
      'ÙÚỤỦŨƯỪỨỰỬỮ'
      'ỲÝỴỶỸ'
      'Đ';

  static const String _diacriticDst =
      'aaaaaaaaaaaaaaaaa'
      'eeeeeeeeeee'
      'iiiii'
      'ooooooooooooooooo'
      'uuuuuuuuuuu'
      'yyyyy'
      'd'
      'AAAAAAAAAAAAAAAAA'
      'EEEEEEEEEEE'
      'IIIII'
      'OOOOOOOOOOOOOOOOO'
      'UUUUUUUUUUU'
      'YYYYY'
      'D';

  static final Map<int, int> _diacriticLookup = {
    for (var i = 0; i < _diacriticSrc.length; i++)
      _diacriticSrc.codeUnitAt(i): _diacriticDst.codeUnitAt(i),
  };

  static final RegExp _combiningMarksRe =
      RegExp(r'[\u0300-\u036f]');

  /// Removes Vietnamese diacritics and converts đ/Đ to d/D.
  static String stripVietnameseDiacritics(String input) {
    final nfc = normalizeVietnameseNfc(input);
    final sb = StringBuffer();
    for (final code in nfc.runes) {
      sb.writeCharCode(_diacriticLookup[code] ?? code);
    }
    return sb.toString().replaceAll(_combiningMarksRe, '');
  }

  /// Applies Unicode NFC, lowercase, space cleanup, and abbreviation expansion.
  static String normalizeText(String text, {bool expandAbbrev = true}) {
    var s = normalizeVietnameseNfc(text).toLowerCase().trim();
    s = s.replaceAll(_multiSpaceRe, ' ');
    if (expandAbbrev && s.isNotEmpty) {
      final tokens = s.split(' ');
      final expanded = <String>[];
      for (final tok in tokens) {
        final m = _tokenAffixRe.firstMatch(tok);
        if (m != null) {
          final prefix = m.group(1)!;
          var core = m.group(2)!;
          final suffix = m.group(3)!;
          core = abbreviations[core] ?? core;
          expanded.add('$prefix$core$suffix');
        } else {
          expanded.add(tok);
        }
      }
      s = expanded.join(' ');
    }
    return s.replaceAll(_multiSpaceRe, ' ').trim();
  }

  /// Strips punctuation for dictionary / TF-IDF matching while preserving spaces.
  static String cleanForMatching(String text) {
    return text
        .replaceAll(_nonWordSpaceRe, ' ')
        .replaceAll(_multiSpaceRe, ' ')
        .trim();
  }

  /// Splits raw input into normalized clauses tagged with local negation status.
  static List<PreprocessedClause> segmentAndTagClauses(String rawText) {
    final rawLower = normalizeVietnameseNfc(rawText).toLowerCase().trim();
    final rawHasDiacritics =
        rawLower != stripVietnameseDiacritics(rawLower);

    final norm = normalizeText(rawText, expandAbbrev: true);
    if (norm.isEmpty) {
      return const [];
    }

    final rawSegments = norm
        .split(_punctSplitRe)
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty);

    final conjRe = rawHasDiacritics ? _conjunctionRe : _asciiConjunctionRe;
    final clauses = <PreprocessedClause>[];

    for (final seg in rawSegments) {
      final parts = <({String? conj, String text})>[];
      var lastIdx = 0;
      String? prevConj;

      for (final m in conjRe.allMatches(seg)) {
        final conj = m.group(1)!.trim();
        final beforeText = seg.substring(0, m.start).trim();
        final prevWord =
            beforeText.isNotEmpty ? beforeText.split(' ').last : '';

        if ((conj == 'còn' || conj == 'con') &&
            _conAdverbPrevWords.contains(prevWord)) {
          continue;
        }
        if ((conj == 'với' || conj == 'voi') &&
            _voiPrepPrevWords.contains(prevWord)) {
          continue;
        }

        final chunk = seg.substring(lastIdx, m.start).trim();
        if (chunk.isNotEmpty) {
          parts.add((conj: prevConj, text: chunk));
        }
        prevConj = conj;
        lastIdx = m.end;
      }

      final tail = seg.substring(lastIdx).trim();
      if (tail.isNotEmpty) {
        parts.add((conj: prevConj, text: tail));
      }

      var prevNegated = false;
      for (final item in parts) {
        final cleaned = cleanForMatching(item.text);
        if (cleaned.isEmpty) {
          continue;
        }
        var isNeg = NegationDetector.detectLocalNegation(cleaned);
        if (!isNeg &&
            (item.conj == 'với' || item.conj == 'voi') &&
            prevNegated &&
            cleaned.split(' ').length <= 5 &&
            !_positiveContrastRe.hasMatch(cleaned)) {
          isNeg = true;
        }
        clauses.add(
          PreprocessedClause(
            rawText: item.text,
            normalizedText: cleaned,
            noDiacriticsText: stripVietnameseDiacritics(cleaned),
            isNegated: isNeg,
          ),
        );
        prevNegated = isNeg;
      }
    }

    return clauses;
  }
}
