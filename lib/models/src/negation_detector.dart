import 'text_preprocessor.dart';

/// Local clause-scoped Vietnamese negation detector.
///
/// Distinguishes genuine symptom absence (`không đau đầu`, `hết sốt`, `đỡ buồn nôn`)
/// from persistent symptoms (`không đỡ`, `không cầm được`) and functional
/// impairment (`không thở được`, `không nhấc lên nổi`).
/// Mirrors `pipeline/text_processing.py` 1:1.
class NegationDetector {
  NegationDetector._();

  static const List<String> _nonNegationExceptionPatterns = [
    r'\b(không|chưa|chẳng|chả)\s+(đỡ|giảm|hết|khỏi|hạ|ngớt|ngừng|dứt|dừng|cầm|tự\s*cầm|cải\s*thiện|thuyên\s*giảm)\b',
    r'\b(cầm|đỡ|hạ|giảm|hết|khỏi|dứt)\s+(không|chưa)\s+(được|nổi|hẳn)\b',
    r'\bmáu\s+(không|chưa|chẳng)\s+(cầm|đông|ngưng|ngừng)\b',
    r'\b(không|chưa)\s+chịu\s+(cầm|đông|hạ|giảm)\b',
    r'\b(không|chưa|chẳng)\s+(thở|đi|bước|lê|lết|nhích|chạy|đứng|nhấc|cử\s*động|nhúc\s*nhích|mở\s*(?:to\s*)?(?:mắt)?|nhìn|thấy\s*đường|nuốt|uống|giữ(?:\s*được|\s*nổi)?|ăn|nói|ngủ|tiểu|ra\s*mồ\s*hôi|đổ\s*mồ\s*hôi|có\s*mồ\s*hôi|có\s*giọt\s*mồ\s*hôi|kiểm\s*soát|kìm|tự\s*chủ|gập|duỗi|co\s*duỗi|xoay|quay|cầm\s*nổi|nắm|chống|chịu\s*lực|đặt\s*bàn\s*chân|chợp\s*mắt|ngậm|hồi|tỉnh)\b',
    r'\b(thở|đi|bước|lê|lết|đứng|nhấc|cử\s*động|nhìn|nuốt|uống|giữ|ăn|nói|ngủ|tiểu|chống|nhúc\s*nhích|mở(?:\s*to)?|xoay|quay|cầm|nắm|ngồi|chịu)\s+(không|chưa)\s+(được|nổi|ra\s*hơi|vững|rõ|thành\s*tiếng|trôi|sâu|chuẩn)\b',
    r'\bmắt\s+mở\s+không\s+lên\b',
    r'\bmất\s+cảm\s+giác\b|\b(không|chưa)\s+(còn\s+)?cảm\s+giác\b',
    r'\bkhông\s+có\s+nước\s+tiểu\b|\bchưa\s+(buồn\s+)?đi\s+tiểu\b',
    r'\b(không|chưa)\s+(nhớ|nhận\s*ra|biết\s*gì|phản\s*ứng|phản\s*xạ|thưa|dậy|tỉnh)\b',
    r'\bngười\s+(không|chưa)\s+cử\s+động\b',
    r'\b(ngừng|hết|không\s*còn)\s+run\b(?=.*\b(lạnh|cứng|rét|đờ|cóng)\b)',
    r'\b(ướt|khô|tím|tái|nhòe|mờ|lú\s*lẫn|bủn\s*rủn|run|ói|nôn|trào|đổ|cháy|sưng|bầm|đỏ|mỏi|đau)\s+hết\b',
    r'\bhết\s+(cả|sạch|trơn|sức|hơi|nước|năng\s*lượng|pin|áo|quần|người|mặt|mình|tay|chân|miệng)\b',
    r'\b(ra|lệch|rút|lấy|thoát|tách|văng|bật|nhảy|gạt|gỡ|cởi)\s+(?:ra\s+)?khỏi\b',
    r'\bđỡ\s+(dậy|kịp|người|lưng|đầu|tay|chân|nhẹ)\b|\b(người|bạn|có\s*người)\s+đỡ\b',
  ];

  // Dart's \b only recognizes ASCII word characters, even in Unicode mode.
  static RegExp _vietnamesePattern(String pattern) => RegExp(
        pattern.replaceAll(r'\b',
            r'(?:(?<![\p{L}\p{N}_])(?=[\p{L}\p{N}_])|(?<=[\p{L}\p{N}_])(?![\p{L}\p{N}_]))'),
        unicode: true,
      );

  static final List<RegExp> _exceptionRes = _nonNegationExceptionPatterns
      .map(_vietnamesePattern)
      .toList(growable: false);

  static final List<RegExp> _asciiExceptionRes = _nonNegationExceptionPatterns
      .map(
        (p) => RegExp(
          TextPreprocessor.stripVietnameseDiacritics(p),
          unicode: true,
        ),
      )
      .toList(growable: false);

  static const List<String> _strongNegationTriggers = [
    r'\bkhông\s+còn\b',
    r'\bkhông\s+có\b',
    r'\bkhông\s+thấy\b',
    r'\bkhông\s+bị\b',
    r'\bkhông\s+hề\b',
    r'\bkhông\s+phải\b',
    r'\bchưa\s+bị\b',
    r'\bchưa\s+thấy\b',
    r'\bchưa\s+từng\b',
    r'\bđã\s+hết\b',
    r'\bđã\s+đỡ\b',
    r'\bđã\s+khỏi\b',
    r'\bđã\s+cầm\s+máu\b',
    r'\bcũng\s+hết\b',
    r'\bcũng\s+đỡ\b',
    r'\bcũng\s+khỏi\b',
    r'\bkhông\b',
    r'\bchưa\b',
    r'\bchẳng\b',
    r'\bchả\b',
    r'\bhết\s+(?:sốt|đau|nhức|buồn\s*nôn|nôn|ói|tiêu\s*chảy|đi\s*ngoài|chóng\s*mặt|choáng|chuột\s*rút|co\s*giật|run|khò\s*khè|nghẹn|khàn|ngứa|sưng|chảy\s*máu|lạnh|khát|bầm|mệt|khó\s*thở|tức\s*ngực)\b',
    r'\bđỡ\s+(?:hẳn|nhiều|rồi|sốt|đau|nhức|buồn\s*nôn|nôn|ói|tiêu\s*chảy|chóng\s*mặt|chuột\s*rút|ngứa|sưng|mệt|khó\s*thở)\b',
    r'\bkhỏi\s+(?:hẳn|rồi|sốt|đau|tiêu\s*chảy|buồn\s*nôn|nôn|ngứa|bệnh)\b',
    r'\b(?:đã|cũng)\s+(?:hết|đỡ|khỏi)\b',
    r'\b(?:hết|đỡ|khỏi)\s+(?:rồi|hẳn)\b',
    r'\bvẫn\s+(?:đứng\s+vững|đi\s+lại\s+bình\s+thường)\b',
  ];

  static final RegExp _strongNegationRe = _vietnamesePattern(
    _strongNegationTriggers.join('|'),
  );

  static const List<String> _unaccentedNegationTriggers = [
    r'\bchua\s+(?:bi|thay|tung|het|do|khoi)\b',
    r'\b(?:da|cung)\s+(?:het|khoi)\b',
    r'\bda\s+cam\s+mau\b',
    r'\bhet\s+(?:sot|dau|nhuc|buon\s*non|non|oi|tieu\s*chay|di\s*ngoai|chong\s*mat|choang|chuot\s*rut|co\s*giat|kho\s*khe|nghen|khan|ngua|sung|chay\s*mau|khat|kho\s*tho)\b',
    r'\bkhoi\s+(?:han|roi|sot|dau|tieu\s*chay|buon\s*non)\b',
  ];

  static final RegExp _unaccentedNegationRe = RegExp(
    _unaccentedNegationTriggers.join('|'),
    unicode: true,
  );

  static final RegExp _asciiKhongRe = RegExp(r'\bkhong\b', unicode: true);
  static final RegExp _asciiRemainingTrigRe = RegExp(
    r'\b(khong|chua|chang|cha|het|do|khoi|cam|dung)\b',
    unicode: true,
  );

  /// Returns true if an isolated normalized clause expresses symptom negation.
  static bool detectLocalNegation(String clauseNorm) {
    var maskedAcc = clauseNorm;
    for (final pat in _exceptionRes) {
      maskedAcc = maskedAcc.replaceAll(pat, ' ');
    }

    final clauseAsc = TextPreprocessor.stripVietnameseDiacritics(clauseNorm);
    final isPureUnaccented = clauseNorm == clauseAsc;

    if (isPureUnaccented) {
      var maskedAsc = clauseAsc;
      for (final pat in _asciiExceptionRes) {
        maskedAsc = maskedAsc.replaceAll(pat, ' ');
      }
      return _asciiKhongRe.hasMatch(maskedAsc) ||
          _unaccentedNegationRe.hasMatch(maskedAsc);
    }

    if (_strongNegationRe.hasMatch(maskedAcc)) {
      var maskedAsc = TextPreprocessor.stripVietnameseDiacritics(maskedAcc);
      for (final pat in _asciiExceptionRes) {
        maskedAsc = maskedAsc.replaceAll(pat, ' ');
      }
      return _asciiRemainingTrigRe.hasMatch(maskedAsc);
    }

    return false;
  }
}
