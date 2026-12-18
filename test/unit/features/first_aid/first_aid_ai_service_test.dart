import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:trekguard_ai/features/first_aid/data/datasources/first_aid_ai_service.dart';
import 'package:trekguard_ai/models/first_aid_models.dart';
import 'package:trekguard_ai/models/integration/onnx_embedding_session.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Bundled guides and confirmed symptoms work without a remote client',
      () async {
    final service = FirstAidAiService();
    addTearDown(service.dispose);
    expect(await service.catalog, hasLength(78));
    final guides = await service.guides;
    expect(guides, hasLength(36));
    expect(guides.values.every((g) => g.steps.isNotEmpty), isTrue);
    final manual = await service.rank({
      'ctx_animal_bite': true,
      'sym_puncture_fang_marks': true,
      'sym_rapid_limb_swelling': true
    });
    expect(manual.first.id, 'venomous_snakebite');
    expect(manual.first.emergencyNote, isNotEmpty);
    expect(await service.predict('không đau đầu'), isEmpty);
    final results = await service
        .predict('Bị rắn độc cắn có 2 dấu răng nanh, sưng lan nhanh');
    expect(results.first.id, manual.first.id);
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('Chat requires corroboration and preserves the context of quick prompts',
      () async {
    final service = FirstAidAiService();
    addTearDown(service.dispose);
    final heat = await service.predict('Chóng mặt, buồn nôn khi đi dưới nắng');
    expect(heat.first.id, 'heat_exhaustion');
    expect(heat.map((g) => g.id), isNot(contains('cardiac_chest_pain')));
    expect(await service.predict('Chóng mặt, buồn nôn'), isEmpty);
    expect(await service.predict('Chóng mặt'), isEmpty);
    final ankle = await service.extract('Trẹo mắt cá chân, không đi được');
    expect(ankle.extractedSymptoms.map((s) => s.symptomId),
        containsAll(['ctx_trauma_fall', 'sym_unable_bear_weight']));
  });

  test('Measure on-device extraction and ranking on the held-out cases',
      () async {
    final service = FirstAidAiService();
    addTearDown(service.dispose);
    const dir = 'lib/models/data';
    Iterable<Map<String, dynamic>> records(String name) =>
        File('$dir/$name.jsonl')
            .readAsLinesSync()
            .where((s) => s.trim().isNotEmpty)
            .map((line) => jsonDecode(line) as Map<String, dynamic>);
    var tp = 0;
    var fp = 0;
    var fn = 0;
    var neg = 0;
    var negFp = 0;
    var samples = 0;
    final tiers = <ExtractionTier, int>{};
    for (final row in records('test_text')) {
      final result = await service.extract(row['text'] as String);
      final expected = {
        for (final label
            in (row['labels'] as List).cast<Map<String, dynamic>>())
          (label['id'] as String, label['negated'] as bool)
      };
      final predicted = {
        for (final s in result.extractedSymptoms) (s.symptomId, s.isNegated)
      };
      for (final s in result.extractedSymptoms) {
        tiers.update(s.tier, (n) => n + 1, ifAbsent: () => 1);
      }
      tp += predicted.intersection(expected).length;
      fp += predicted.difference(expected).length;
      fn += expected.difference(predicted).length;
      for (final (id, absent) in expected) {
        if (absent) {
          neg++;
          if (predicted.contains((id, false))) negFp++;
        }
      }
      samples++;
    }
    var top1 = 0;
    var top5 = 0;
    var total = 0;
    for (final row in records('test_rank')) {
      final guides = await service.rank({
        for (final id in (row['present_ids'] as List).cast<String>()) id: true,
        for (final id in (row['negated_ids'] as List).cast<String>()) id: false,
      });
      if (guides.firstOrNull?.id == row['target_disease_id']) top1++;
      if (guides.any((g) => g.id == row['target_disease_id'])) top5++;
      total++;
    }
    // Emit reproducible evaluation counts in the native test report.
    // ignore: avoid_print
    print(
        'Dart INT8 n=$samples TP=$tp FP=$fp FN=$fn negFP=$negFp/$neg tiers=$tiers top1=$top1 top5=$top5/$total');
    expect(samples, greaterThan(0));
    expect(tiers[ExtractionTier.embedding], isPositive,
        reason: 'Tier 3 must run without fallback');
    expect(total, greaterThan(0));
    expect(top5 / total, greaterThanOrEqualTo(0.9));
  }, skip: !const bool.fromEnvironment('TEST_NATIVE_ONNX'));

  test('ONNX INT8 and SentencePiece match the Python reference', () async {
    const dir = 'lib/models/build_assets';
    final tokenizer = SentencePieceTokenizer.fromJsonString(
        File('$dir/sp_vocab.json').readAsStringSync());
    final cases =
        jsonDecode(File('$dir/parity_test_cases.json').readAsStringSync())
            as List;
    final ort = await OnnxRuntimeEmbeddingSession.fromModelBytes(
        File('$dir/e5_small_int8.onnx').readAsBytesSync());
    addTearDown(ort.close);
    expect(cases, hasLength(100));
    for (final c in cases.cast<Map<String, dynamic>>()) {
      final seq = tokenizer.encode(c['query_text'] as String);
      expect(seq.inputIds, c['input_ids']);
      expect(seq.attentionMask, c['attention_mask']);
      final out = await ort.runEmbedding(seq);
      final expected = (c['embedding'] as List).cast<num>();
      // Dynamic quantization differs slightly between batch and single inference.
      var dot = 0.0;
      for (var i = 0; i < out.length; i++) {
        dot += out[i] * expected[i];
      }
      expect(dot, greaterThan(0.99));
    }
  }, skip: !const bool.fromEnvironment('TEST_NATIVE_ONNX'));
}
