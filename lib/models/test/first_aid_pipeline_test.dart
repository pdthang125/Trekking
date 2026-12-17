import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../first_aid_models.dart';

Directory _resolveModelsRoot() {
  final candidates = [
    Directory('lib/models'),
    Directory('.'),
    Directory('..'),
  ];
  for (final dir in candidates) {
    if (File('${dir.path}/data/diseases.json').existsSync()) {
      return dir;
    }
  }
  throw StateError(
    'Could not locate lib/models/data/diseases.json from ${Directory.current.path}',
  );
}

void main() {
  late Directory root;
  late FirstAidEngine engine;

  setUpAll(() {
    root = _resolveModelsRoot();
    final tfidfFile = File('${root.path}/build_assets/tfidf_index.bin');
    final manifestFile = File('${root.path}/build_assets/assets_manifest.json');

    engine = FirstAidEngine.create(
      FirstAidAssetBundle(
        diseasesJson:
            File('${root.path}/data/diseases.json').readAsStringSync(),
        symptomsJson:
            File('${root.path}/data/symptoms.json').readAsStringSync(),
        matrixCsv: File('${root.path}/data/matrix.csv').readAsStringSync(),
        firstAidJson:
            File('${root.path}/data/first_aid.json').readAsStringSync(),
        tfidfIndexBytes:
            tfidfFile.existsSync() ? tfidfFile.readAsBytesSync() : null,
        manifestJson:
            manifestFile.existsSync() ? manifestFile.readAsStringSync() : null,
      ),
    );
  });

  tearDownAll(() async {
    await engine.dispose();
  });

  group('TextPreprocessor & Vietnamese NFC', () {
    test('normalizes NFD decomposed Vietnamese into NFC', () {
      const nfd = 'kho\u0301 tho\u031B\u0309 qua\u0301'; // khó thở quá (NFD)
      final norm = TextPreprocessor.normalizeVietnameseNfc(nfd);
      expect(norm, 'khó thở quá');
      expect(TextPreprocessor.stripVietnameseDiacritics(norm), 'kho tho qua');
    });

    test('expands Spec abbreviations and splits clauses cleanly', () {
      final clauses = TextPreprocessor.segmentAndTagClauses(
        'Sốt cao 39 độ nhưng ko đau đầu, kèm đi ngoài nhiều lần',
      );
      expect(clauses.length, 3);
      expect(clauses[0].normalizedText, 'sốt cao 39 độ');
      expect(clauses[0].isNegated, isFalse);
      expect(clauses[1].normalizedText, 'không đau đầu');
      expect(clauses[1].isNegated, isTrue);
      expect(clauses[2].normalizedText, 'đi ngoài nhiều lần');
      expect(clauses[2].isNegated, isFalse);
    });

    test('does not split "không còn" or "chứ không" incorrectly', () {
      final clauses = TextPreprocessor.segmentAndTagClauses(
        'Bị ong đốt chỗ đốt nhức buốt mà ko còn ngòi',
      );
      expect(clauses.last.normalizedText, 'không còn ngòi');
      expect(clauses.last.isNegated, isTrue);

      final clauses2 = TextPreprocessor.segmentAndTagClauses(
        'Đau đầu nhẹ thôi chứ ko đau đầu dữ dội',
      );
      expect(clauses2.length, 2);
      expect(clauses2[0].isNegated, isFalse);
      expect(clauses2[1].normalizedText, 'không đau đầu dữ dội');
      expect(clauses2[1].isNegated, isTrue);
    });

    test('splits unaccented compound sentences on ASCII conjunctions', () {
      final clauses = TextPreprocessor.segmentAndTagClauses(
        'bi ran can vao ban chan nhung khong bi kho tho hay mo mat',
      );
      expect(clauses.length, 2);
      expect(clauses[0].isNegated, isFalse);
      expect(clauses[1].isNegated, isTrue);
    });
  });

  group('Local Negation Edge Cases', () {
    test('preserves active negation for persistent/impairment phrases', () {
      final cases = [
        'chảy máu nhiều không cầm được',
        'chân không nhấc lên nổi',
        'thở không nổi luôn',
        'không thở được',
        'nước uống vào là ói hết không giữ nổi',
        'sốt vẫn chưa hạ',
        'da đỏ rát phồng rộp',
        'bắp chân bị chuột rút cứng đơ',
        'ngừng run dù vẫn lạnh cóng, cơ cứng đơ',
      ];
      for (final text in cases) {
        final clauses = TextPreprocessor.segmentAndTagClauses(text);
        expect(
          clauses.any((c) => c.isNegated),
          isFalse,
          reason: 'Expected positive (isNegated=false) for: "$text"',
        );
      }
    });

    test('detects genuine local symptom negation', () {
      final negCases = [
        'không đau đầu',
        'hết sốt rồi',
        'đã đỡ buồn nôn',
        'chưa bị ngất xỉu',
        'không thấy mẩn đỏ',
        'vết cắn đã cầm máu rồi',
      ];
      for (final text in negCases) {
        final clauses = TextPreprocessor.segmentAndTagClauses(text);
        expect(
          clauses.every((c) => c.isNegated),
          isTrue,
          reason: 'Expected negated (isNegated=true) for: "$text"',
        );
      }
    });
  });

  group('Hybrid Extraction & Exception Handling', () {
    test('extracts symptoms & negation tags accurately from multi-clause text',
        () async {
      final res = await engine.extractSymptoms(
        'Lên độ cao 3000m bị đau đầu và buồn nôn nhưng không khó thở',
      );
      expect(res.needsManualQuickSelect, isFalse);
      final byId = {for (final s in res.extractedSymptoms) s.symptomId: s};
      expect(byId['ctx_high_altitude']?.isNegated, isFalse);
      expect(byId['sym_headache']?.isNegated, isFalse);
      expect(byId['sym_nausea']?.isNegated, isFalse);
      expect(byId['sym_shortness_of_breath']?.isNegated, isTrue);
    });

    test('triggers Exception 1 quick-select catalog when nothing extracts',
        () async {
      final res = await engine.extractSymptoms('hôm nay trời nhiều mây quá');
      expect(res.needsManualQuickSelect, isTrue);
      expect(res.extractedSymptoms, isEmpty);
      expect(res.noticeMessage, isNotEmpty);

      final catalog = engine.getQuickSelectCatalog();
      expect(catalog.groups.keys, contains('Chấn thương'));
      expect(catalog.groups.keys, contains('Tiêu hóa'));
      expect(catalog.groups.keys, contains('Hô hấp/Tim mạch'));
      expect(catalog.groups.keys, contains('Môi trường/Côn trùng'));
    });
  });

  group('Log-Odds + Context Gate Disease Ranking', () {
    test('ranks HAPE first when high altitude + resting dyspnea + frothy sputum',
        () {
      final res = engine.rankDiseases(
        presentIds: const [
          'ctx_high_altitude',
          'sym_dyspnea_at_rest',
          'sym_cough_frothy_sputum',
          'sym_rapid_breathing',
        ],
        negatedIds: const [],
      );
      expect(res.insufficientInformation, isFalse);
      expect(res.rankedDiseases.length, lessThanOrEqualTo(5));
      expect(res.rankedDiseases.first.disease.id, 'hape_altitude');
      expect(res.rankedDiseases.first.disease.isDangerous, isTrue);
      expect(res.rankedDiseases.first.guide?.hasEmergencyBanner, isTrue);
    });

    test('penalizes context-gated disease when required context is absent', () {
      final withoutCtx = engine.rankDiseases(
        presentIds: const ['sym_ataxia_loss_balance', 'sym_confusion_disorientation'],
        negatedIds: const [],
      );
      final withCtx = engine.rankDiseases(
        presentIds: const [
          'ctx_high_altitude',
          'sym_ataxia_loss_balance',
          'sym_confusion_disorientation',
        ],
        negatedIds: const [],
      );
      final haceNoCtx = withoutCtx.rankedDiseases
          .where((r) => r.disease.id == 'hace_altitude')
          .toList();
      expect(haceNoCtx, isEmpty);
      expect(withCtx.rankedDiseases.first.disease.id, 'hace_altitude');
    });

    test('triggers Exception 2 when no disease clears threshold', () {
      final res = engine.rankDiseases(
        presentIds: const [],
        negatedIds: const ['sym_high_fever'],
      );
      expect(res.insufficientInformation, isTrue);
      expect(res.rankedDiseases, isEmpty);
      expect(res.noticeMessage, isNotEmpty);
    });
  });

  group('SentencePiece Unigram Tokenizer & Parity Check', () {
    test('tokenizes Unigram Viterbi with Metaspace and fuse_unk correctly', () {
      final miniVocab = json.encode({
        'bos_token_id': 0,
        'pad_token_id': 1,
        'eos_token_id': 2,
        'unk_token_id': 3,
        'max_seq_length': 16,
        'normalizer': {'type': 'NFKC'},
        'pre_tokenizer': {
          'type': 'Metaspace',
          'replacement': '\u2581',
          'prepend_scheme': 'always',
          'split': true,
        },
        'vocab': [
          ['<s>', 0.0],
          ['<pad>', 0.0],
          ['</s>', 0.0],
          ['<unk>', 0.0],
          ['\u2581khó', -2.0],
          ['\u2581thở', -2.0],
          ['\u2581', -1.0],
        ],
      });

      final tok = SentencePieceTokenizer.fromJsonString(miniVocab);
      final enc = tok.encode('khó thở xyz');
      expect(enc.inputIds.toList(), [0, 4, 5, 6, 3, 2]);
      expect(enc.attentionMask.toList(), [1, 1, 1, 1, 1, 1]);
    });

    test('passes 100-sentence parity check if exported assets exist', () {
      final spVocabFile = File('${root.path}/build_assets/sp_vocab.json');
      final parityFile =
          File('${root.path}/build_assets/parity_test_cases.json');
      if (!spVocabFile.existsSync() || !parityFile.existsSync()) {
        // Run `python pipeline/04_export_onnx_and_assets.py` to generate these!
        return;
      }

      final tokenizer =
          SentencePieceTokenizer.fromJsonString(spVocabFile.readAsStringSync());
      final cases =
          json.decode(parityFile.readAsStringSync()) as List<dynamic>;
      expect(cases.length, 100);

      for (var i = 0; i < cases.length; i++) {
        final item = cases[i] as Map<String, dynamic>;
        final queryText = item['query_text'] as String;
        final expectedIds = (item['input_ids'] as List<dynamic>)
            .map((e) => (e as num).toInt())
            .toList();
        final expectedMask = (item['attention_mask'] as List<dynamic>)
            .map((e) => (e as num).toInt())
            .toList();

        final actual = tokenizer.encode(queryText);
        expect(
          actual.inputIds.toList(),
          expectedIds,
          reason: 'input_ids mismatch at parity case $i: "$queryText"',
        );
        expect(
          actual.attentionMask.toList(),
          expectedMask,
          reason: 'attention_mask mismatch at parity case $i: "$queryText"',
        );
      }
    });
  });

  group('Background Isolate Worker', () {
    test('initializes engine and runs extraction + ranking off main thread',
        () async {
      final tfidfFile = File('${root.path}/build_assets/tfidf_index.bin');
      final manifestFile =
          File('${root.path}/build_assets/assets_manifest.json');
      final worker = await FirstAidIsolateWorker.spawn(
        diseasesJson:
            File('${root.path}/data/diseases.json').readAsStringSync(),
        symptomsJson:
            File('${root.path}/data/symptoms.json').readAsStringSync(),
        matrixCsv: File('${root.path}/data/matrix.csv').readAsStringSync(),
        firstAidJson:
            File('${root.path}/data/first_aid.json').readAsStringSync(),
        tfidfIndexBytes:
            tfidfFile.existsSync() ? tfidfFile.readAsBytesSync() : null,
        manifestJson:
            manifestFile.existsSync() ? manifestFile.readAsStringSync() : null,
      );

      try {
        final ext = await worker.extractSymptoms(
          'Bị rắn độc cắn có 2 dấu răng nanh, sưng lan nhanh',
        );
        final present = ext.extractedSymptoms
            .where((s) => !s.isNegated)
            .map((s) => s.symptomId)
            .toList();
        final rank = await worker.rankDiseases(
          presentIds: present,
          negatedIds: const [],
        );
        expect(rank.rankedDiseases.first.disease.id, 'venomous_snakebite');
      } finally {
        await worker.dispose();
      }
    });
  });
}
