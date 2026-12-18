"""Vietnamese preprocessing, clause segmentation, and local negation tagging.

Mirrors `lib/models/src/text_preprocessor.dart` and
`lib/models/src/negation_detector.dart` identically so offline Python
evaluation matches Flutter/Dart runtime behavior.
"""

from __future__ import annotations

import re
import unicodedata
from dataclasses import dataclass

# Unambiguous slang / chat abbreviations (word-boundary matched, Spec Section 2)
UNAMBIGUOUS_ABBREVIATIONS: dict[str, str] = {
    "ko": "không",
    "k": "không",
    "kg": "không",
    "khg": "không",
    "khong": "không",
    "hok": "không",
    "hem": "không",
    "dc": "được",
    "đc": "được",
    "bt": "bình thường",
    "cx": "cũng",
    "trc": "trước",
    "vs": "với",
    "dg": "đang",
    "đg": "đang",
    "ng": "người",
    "nc": "nước",
    "j": "gì",
    "nhiu": "nhiều",
    "nhìu": "nhiều",
}

_PUNCT_SPLIT_RE = re.compile(r"[.,;!?\n/\u2014\u2013:]+|\s+-\s+")

# Multi-word conjunctions first, then single-word conjunctions (Spec Section 2)
# NOTE: Do NOT put "chứ không" here — keep "không" inside the second clause!
_CONJUNCTIONS = [
    "nhưng mà",
    "tuy nhiên",
    "kèm theo",
    "sau đó",
    "thêm vào đó",
    "đồng thời",
    "ngoài ra",
    "nhưng",
    "mà",
    "kèm",
    "với",
    "còn",
    "rồi",
    "xong",
    "chứ",
]

_ASCII_CONJUNCTIONS = [
    "nhung ma",
    "tuy nhien",
    "kem theo",
    "sau do",
    "them vao do",
    "dong thoi",
    "ngoai ra",
    "nhung",
    "ma",
    "kem",
    "voi",
    "con",
    "roi",
    "xong",
    "chu",
]

_CONJUNCTION_RE = re.compile(
    r"(?:^|\s)("
    + "|".join(re.escape(c) for c in _CONJUNCTIONS)
    + r")(?=\s|$)",
    flags=re.UNICODE,
)

_ASCII_CONJUNCTION_RE = re.compile(
    r"(?:^|\s)("
    + "|".join(re.escape(c) for c in _ASCII_CONJUNCTIONS)
    + r")(?=\s|$)",
    flags=re.UNICODE,
)

_CON_ADVERB_PREV_WORDS = {
    "không", "chưa", "chẳng", "chả", "vẫn", "đang", "cũng", "vừa", "mới",
    "khong", "chua", "van", "dang", "cung", "vua", "moi",
}
_VOI_PREP_PREV_WORDS = {
    "so", "chuyện", "ứng", "xúc", "thích", "quen", "lạ", "giống", "khác",
    "chuyen", "ung", "xuc", "thich", "la", "giong", "khac",
}

# Exceptions where negation tokens express persistent symptoms, functional inability,
# or non-negation senses ("hết" as quantifier, "khỏi" as "away from", "đỡ" as "support").
_NON_NEGATION_EXCEPTION_PATTERNS = [
    # Non-recovery / persistent symptoms (double negation -> active symptom!)
    r"\b(không|chưa|chẳng|chả)\s+(đỡ|giảm|hết|khỏi|hạ|ngớt|ngừng|dứt|dừng|cầm|tự\s*cầm|cải\s*thiện|thuyên\s*giảm)\b",
    r"\b(cầm|đỡ|hạ|giảm|hết|khỏi|dứt)\s+(không|chưa)\s+(được|nổi|hẳn)\b",
    r"\bmáu\s+(không|chưa|chẳng)\s+(cầm|đông|ngưng|ngừng)\b",
    r"\b(không|chưa)\s+chịu\s+(cầm|đông|hạ|giảm)\b",
    # Functional inability / impairment (positive symptom!)
    r"\b(không|chưa|chẳng)\s+(thở|đi|bước|lê|lết|nhích|chạy|đứng|nhấc|cử\s*động|nhúc\s*nhích|mở\s*(?:to\s*)?(?:mắt)?|nhìn|thấy\s*đường|nuốt|uống|giữ(?:\s*được|\s*nổi)?|ăn|nói|ngủ|tiểu|ra\s*mồ\s*hôi|đổ\s*mồ\s*hôi|có\s*mồ\s*hôi|có\s*giọt\s*mồ\s*hôi|kiểm\s*soát|kìm|tự\s*chủ|gập|duỗi|co\s*duỗi|xoay|quay|cầm\s*nổi|nắm|chống|chịu\s*lực|đặt\s*bàn\s*chân|chợp\s*mắt|ngậm|hồi|tỉnh)\b",
    r"\b(thở|đi|bước|lê|lết|đứng|nhấc|cử\s*động|nhìn|nuốt|uống|giữ|ăn|nói|ngủ|tiểu|chống|nhúc\s*nhích|mở(?:\s*to)?|xoay|quay|cầm|nắm|ngồi|chịu)\s+(không|chưa)\s+(được|nổi|ra\s*hơi|vững|rõ|thành\s*tiếng|trôi|sâu|chuẩn)\b",
    r"\bmắt\s+mở\s+không\s+lên\b",
    r"\bmất\s+cảm\s+giác\b|\b(không|chưa)\s+(còn\s+)?cảm\s+giác\b",
    r"\bkhông\s+có\s+nước\s+tiểu\b|\bchưa\s+(buồn\s+)?đi\s+tiểu\b",
    r"\b(không|chưa)\s+(nhớ|nhận\s*ra|biết\s*gì|phản\s*ứng|phản\s*xạ|thưa|dậy|tỉnh)\b",
    r"\bngười\s+(không|chưa)\s+cử\s+động\b",
    # Severe hypothermia cue: "ngừng run" / "hết run" when stiff/cold is active symptom
    r"\b(ngừng|hết|không\s*còn)\s+run\b(?=.*\b(lạnh|cứng|rét|đờ|cóng)\b)",
    # "hết" used as quantifier ("completely/all") rather than symptom recovery
    r"\b(ướt|khô|tím|tái|nhòe|mờ|lú\s*lẫn|bủn\s*rủn|run|ói|nôn|trào|đổ|cháy|sưng|bầm|đỏ|mỏi|đau)\s+hết\b",
    r"\bhết\s+(cả|sạch|trơn|sức|hơi|nước|năng\s*lượng|pin|áo|quần|người|mặt|mình|tay|chân|miệng)\b",
    # "khỏi" used as preposition ("away/out of")
    r"\b(ra|lệch|rút|lấy|thoát|tách|văng|bật|nhảy|gạt|gỡ|cởi)\s+(?:ra\s+)?khỏi\b",
    # "đỡ" used as physical support ("catch/lift/prop up")
    r"\bđỡ\s+(dậy|kịp|người|lưng|đầu|tay|chân|nhẹ)\b|\b(người|bạn|có\s*người)\s+đỡ\b",
]

_EXCEPTION_RES = [
    re.compile(p, flags=re.UNICODE) for p in _NON_NEGATION_EXCEPTION_PATTERNS
]

# Accented negation triggers
_STRONG_NEGATION_TRIGGERS = [
    r"\bkhông\s+còn\b",
    r"\bkhông\s+có\b",
    r"\bkhông\s+thấy\b",
    r"\bkhông\s+bị\b",
    r"\bkhông\s+hề\b",
    r"\bkhông\s+phải\b",
    r"\bchưa\s+bị\b",
    r"\bchưa\s+thấy\b",
    r"\bchưa\s+từng\b",
    r"\bđã\s+hết\b",
    r"\bđã\s+đỡ\b",
    r"\bđã\s+khỏi\b",
    r"\bđã\s+cầm\s+máu\b",
    r"\bcũng\s+hết\b",
    r"\bcũng\s+đỡ\b",
    r"\bcũng\s+khỏi\b",
    r"\bkhông\b",
    r"\bchưa\b",
    r"\bchẳng\b",
    r"\bchả\b",
    r"\bhết\s+(?:sốt|đau|nhức|buồn\s*nôn|nôn|ói|tiêu\s*chảy|đi\s*ngoài|chóng\s*mặt|choáng|chuột\s*rút|co\s*giật|run|khò\s*khè|nghẹn|khàn|ngứa|sưng|chảy\s*máu|lạnh|khát|bầm|mệt|khó\s*thở|tức\s*ngực)\b",
    r"\bđỡ\s+(?:hẳn|nhiều|rồi|sốt|đau|nhức|buồn\s*nôn|nôn|ói|tiêu\s*chảy|chóng\s*mặt|chuột\s*rút|ngứa|sưng|mệt|khó\s*thở)\b",
    r"\bkhỏi\s+(?:hẳn|rồi|sốt|đau|tiêu\s*chảy|buồn\s*nôn|nôn|ngứa|bệnh)\b",
    r"\b(?:đã|cũng)\s+(?:hết|đỡ|khỏi)\b",
    r"\b(?:hết|đỡ|khỏi)\s+(?:rồi|hẳn)\b",
    r"\bvẫn\s+(?:đứng\s+vững|đi\s+lại\s+bình\s+thường)\b",
]
_STRONG_NEGATION_RE = re.compile(
    "|".join(_STRONG_NEGATION_TRIGGERS), flags=re.UNICODE
)

# Unaccented-only safe negation triggers (ONLY run when clause has no diacritics!
# Excludes ambiguous ASCII words like "da do" == "da đỏ" or "cung do" == "cứng đơ").
_UNACCENTED_NEGATION_TRIGGERS = [
    r"\bchua\s+(?:bi|thay|tung|het|do|khoi)\b",
    r"\b(?:da|cung)\s+(?:het|khoi)\b",
    r"\bda\s+cam\s+mau\b",
    r"\bhet\s+(?:sot|dau|nhuc|buon\s*non|non|oi|tieu\s*chay|di\s*ngoai|chong\s*mat|choang|chuot\s*rut|co\s*giat|kho\s*khe|nghen|khan|ngua|sung|chay\s*mau|khat|kho\s*tho)\b",
    r"\bkhoi\s+(?:han|roi|sot|dau|tieu\s*chay|buon\s*non)\b",
]
_UNACCENTED_NEGATION_RE = re.compile(
    "|".join(_UNACCENTED_NEGATION_TRIGGERS), flags=re.UNICODE
)

_POSITIVE_CONTRAST_RE = re.compile(
    r"\b(vẫn|nhưng|mà|chỉ|còn|đang|van|nhung|ma|chi|dang)\b", flags=re.UNICODE
)

_VIETNAMESE_DIACRITIC_MAP = str.maketrans(
    "àáạảãâầấậẩẫăằắặẳẵ"
    "èéẹẻẽêềếệểễ"
    "ìíịỉĩ"
    "òóọỏõôồốộổỗơờớợởỡ"
    "ùúụủũưừứựửữ"
    "ỳýỵỷỹ"
    "đ"
    "ÀÁẠẢÃÂẦẤẬẨẪĂẰẮẶẲẴ"
    "ÈÉẸẺẼÊỀẾỆỂỄ"
    "ÌÍỊỈĨ"
    "ÒÓỌỎÕÔỒỐỘỔỖƠỜỚỢỞỠ"
    "ÙÚỤỦŨƯỪỨỰỬỮ"
    "ỲÝỴỶỸ"
    "Đ",
    "aaaaaaaaaaaaaaaaa"
    "eeeeeeeeeee"
    "iiiii"
    "ooooooooooooooooo"
    "uuuuuuuuuuu"
    "yyyyy"
    "d"
    "AAAAAAAAAAAAAAAAA"
    "EEEEEEEEEEE"
    "IIIII"
    "OOOOOOOOOOOOOOOOO"
    "UUUUUUUUUUU"
    "YYYYY"
    "D",
)

_NON_WORD_SPACE_RE = re.compile(r"[^\w\s]", flags=re.UNICODE)
_MULTI_SPACE_RE = re.compile(r"\s+")


@dataclass(frozen=True)
class PreprocessedClause:
    raw_text: str
    normalized_text: str
    no_diacritics_text: str
    is_negated: bool


def strip_vietnamese_diacritics(text: str) -> str:
    """Removes Vietnamese tone marks and converts đ/Đ -> d/D."""
    nfc = unicodedata.normalize("NFC", text)
    decomposed = nfc.translate(_VIETNAMESE_DIACRITIC_MAP)
    no_marks = "".join(
        ch for ch in unicodedata.normalize("NFD", decomposed)
        if unicodedata.category(ch) != "Mn"
    )
    return unicodedata.normalize("NFC", no_marks)


_ASCII_EXCEPTION_RES = [
    re.compile(strip_vietnamese_diacritics(p), flags=re.UNICODE)
    for p in _NON_NEGATION_EXCEPTION_PATTERNS
]


def normalize_text(text: str, expand_abbrev: bool = True) -> str:
    """Applies Unicode NFC, lowercase, space cleanup, and abbreviation expansion."""
    s = unicodedata.normalize("NFC", text).lower().strip()
    s = _MULTI_SPACE_RE.sub(" ", s)
    if expand_abbrev and s:
        tokens = s.split(" ")
        expanded: list[str] = []
        for tok in tokens:
            m = re.match(r"^([^\w]*)([\w]+)([^\w]*)$", tok, flags=re.UNICODE)
            if m:
                prefix, core, suffix = m.groups()
                core = UNAMBIGUOUS_ABBREVIATIONS.get(core, core)
                expanded.append(f"{prefix}{core}{suffix}")
            else:
                expanded.append(tok)
        s = " ".join(expanded)
    return _MULTI_SPACE_RE.sub(" ", s).strip()


def clean_for_matching(text: str) -> str:
    """Removes punctuation for dictionary / TF-IDF matching while keeping spaces."""
    s = _NON_WORD_SPACE_RE.sub(" ", text)
    return _MULTI_SPACE_RE.sub(" ", s).strip()


def _detect_local_negation(clause_norm: str) -> bool:
    """Determines whether an isolated clause expresses absence/negation of symptom."""
    masked_acc = clause_norm
    for pat in _EXCEPTION_RES:
        masked_acc = pat.sub(" ", masked_acc)

    clause_asc = strip_vietnamese_diacritics(clause_norm)
    is_pure_unaccented = clause_norm == clause_asc

    if is_pure_unaccented:
        masked_asc = clause_asc
        for pat in _ASCII_EXCEPTION_RES:
            masked_asc = pat.sub(" ", masked_asc)
        return bool(
            re.search(r"\bkhong\b", masked_asc)
            or _UNACCENTED_NEGATION_RE.search(masked_asc)
        )

    if _STRONG_NEGATION_RE.search(masked_acc):
        masked_asc = strip_vietnamese_diacritics(masked_acc)
        for pat in _ASCII_EXCEPTION_RES:
            masked_asc = pat.sub(" ", masked_asc)
        return bool(
            re.search(
                r"\b(khong|chua|chang|cha|het|do|khoi|cam|dung)\b",
                masked_asc,
            )
        )

    return False


def segment_and_tag_clauses(raw_text: str) -> list[PreprocessedClause]:
    """Splits input text into clean clauses and tags local negation per clause."""
    raw_lower = unicodedata.normalize("NFC", raw_text).lower().strip()
    raw_has_diacritics = raw_lower != strip_vietnamese_diacritics(raw_lower)

    norm = normalize_text(raw_text, expand_abbrev=True)
    if not norm:
        return []

    raw_segments = [seg.strip() for seg in _PUNCT_SPLIT_RE.split(norm) if seg.strip()]
    clauses: list[PreprocessedClause] = []
    conj_re = _CONJUNCTION_RE if raw_has_diacritics else _ASCII_CONJUNCTION_RE

    for seg in raw_segments:
        parts: list[tuple[str | None, str]] = []
        last_idx = 0
        prev_conj: str | None = None
        for m in conj_re.finditer(seg):
            conj = m.group(1).strip()
            before_text = seg[: m.start()].strip()
            prev_word = before_text.split()[-1] if before_text else ""

            if conj in ("còn", "con") and prev_word in _CON_ADVERB_PREV_WORDS:
                continue
            if conj in ("với", "voi") and prev_word in _VOI_PREP_PREV_WORDS:
                continue

            chunk = seg[last_idx : m.start()].strip()
            if chunk:
                parts.append((prev_conj, chunk))
                prev_conj = conj
            else:
                prev_conj = conj
            last_idx = m.end()
        tail = seg[last_idx:].strip()
        if tail:
            parts.append((prev_conj, tail))

        prev_negated = False
        for conj, part in parts:
            cleaned = clean_for_matching(part)
            if not cleaned:
                continue
            is_neg = _detect_local_negation(cleaned)
            if (
                not is_neg
                and conj in ("với", "voi")
                and prev_negated
                and len(cleaned.split()) <= 5
                and not _POSITIVE_CONTRAST_RE.search(cleaned)
            ):
                is_neg = True

            clauses.append(
                PreprocessedClause(
                    raw_text=part,
                    normalized_text=cleaned,
                    no_diacritics_text=strip_vietnamese_diacritics(cleaned),
                    is_negated=is_neg,
                )
            )
            prev_negated = is_neg

    return clauses
