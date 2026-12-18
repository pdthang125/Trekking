import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';
import '../../../../models/first_aid_models.dart' as ai;
import '../../../../models/integration/onnx_embedding_session.dart';
import '../../domain/entities/first_aid_entities.dart';

Future<ai.EmbeddingInferenceSession?> _openModel(Uint8List? bytes) =>
    OnnxRuntimeEmbeddingSession.fromModelBytes(bytes!);

@lazySingleton
class FirstAidAiService {
  static const _data = 'lib/models/data';
  static const _assets = 'lib/models/build_assets';
  Future<ai.FirstAidIsolateWorker>? _basic;
  Future<ai.FirstAidIsolateWorker>? _semantic;
  bool _semanticUnavailable = false;

  Future<ai.FirstAidIsolateWorker> get _lookup =>
      _basic ??= _start(semantic: false);
  Future<Map<String, FirstAidGuide>>? _guides;
  Future<List<ai.Symptom>>? _catalog;

  Future<List<ai.Symptom>> get catalog =>
      _catalog ??= _loadList('symptoms', ai.Symptom.fromJson);
  Future<Map<String, FirstAidGuide>> get guides => _guides ??= _loadGuides();

  Future<List<T>> _loadList<T>(
      String file, T Function(Map<String, dynamic>) parse) async {
    final rows =
        jsonDecode(await rootBundle.loadString('$_data/$file.json')) as List;
    return rows.cast<Map<String, dynamic>>().map(parse).toList(growable: false);
  }

  Future<Map<String, FirstAidGuide>> _loadGuides() async {
    final diseases = await _loadList('diseases', ai.Disease.fromJson);
    final entries = await _loadList('first_aid', ai.FirstAidGuide.fromJson);
    final result = <String, FirstAidGuide>{};
    for (final disease in diseases) {
      final guide = entries.singleWhere((g) => g.diseaseId == disease.id);
      final description = [disease.shortDesc, guide.reviewer]
          .where((s) => s.isNotEmpty)
          .join('\n\n');
      final evacuation =
          guide.whenToEvacuate.isEmpty ? null : guide.whenToEvacuate.join('\n');
      result[disease.id] = FirstAidGuide(
        id: disease.id,
        conditionName: disease.name,
        conditionNameVi: disease.name,
        severity:
            disease.isDangerous ? SeverityLevel.danger : SeverityLevel.warning,
        emergencyNote: guide.emergencyNote,
        description: description,
        descriptionVi: description,
        steps: [
          for (final (i, text) in guide.steps.indexed)
            FirstAidStep(
                stepNumber: i + 1, instruction: text, instructionVi: text)
        ],
        doNots: guide.doNot,
        doNotsVi: guide.doNot,
        whenToEvacuate: evacuation,
        whenToEvacuateVi: evacuation,
        tags: [disease.category, ...disease.requiredContexts],
      );
    }
    return Map.unmodifiable(result);
  }

  Future<Uint8List> _bytes(String name) async =>
      Uint8List.sublistView(await rootBundle.load('$_assets/$name'));

  Future<ai.FirstAidIsolateWorker> _start({required bool semantic}) async {
    return ai.FirstAidIsolateWorker.spawn(
      diseasesJson: await rootBundle.loadString('$_data/diseases.json'),
      symptomsJson: await rootBundle.loadString('$_data/symptoms.json'),
      matrixCsv: await rootBundle.loadString('$_data/matrix.csv'),
      firstAidJson: await rootBundle.loadString('$_data/first_aid.json'),
      manifestJson:
          await rootBundle.loadString('$_assets/assets_manifest.json'),
      tfidfIndexBytes: await _bytes('tfidf_index.bin'),
      passageEmbeddingsBytes:
          semantic ? await _bytes('symptom_embeddings_int8.bin') : null,
      spVocabJson: semantic
          ? await rootBundle.loadString('$_assets/sp_vocab.json', cache: false)
          : null,
      onnxModelBytes: semantic ? await _bytes('e5_small_int8.onnx') : null,
      sessionFactory: semantic ? _openModel : null,
    );
  }

  Future<ai.ExtractionResponse> extract(String text) async {
    final first = await (await _lookup).extractSymptoms(text);
    // Avoid loading the 113 MiB model if the first two tiers cover every clause.
    final matched = first.extractedSymptoms.map((s) => s.matchedClause).toSet();
    if (_semanticUnavailable ||
        first.clauses.every((clause) => matched.contains(clause.rawText))) {
      return first;
    }
    final current = _semantic ??= _start(semantic: true);
    try {
      return await (await current).extractSymptoms(text);
    } on Object catch (error) {
      if (identical(current, _semantic)) {
        _semanticUnavailable = true;
        _semantic = null;
        debugPrint('ONNX unavailable, using dictionary and TF-IDF ($error)');
        final old = await current.then<ai.FirstAidIsolateWorker?>((w) => w,
            onError: (_) => null);
        await old?.dispose();
      }
      return first;
    }
  }

  Future<List<FirstAidGuide>> rank(Map<String, bool> confirmed,
      {bool preview = false}) async {
    // Manual selection and ranking stay available while ONNX is starting.
    final result = await (await _lookup).rankDiseases(
      presentIds: [
        for (final entry in confirmed.entries)
          if (entry.value) entry.key
      ],
      negatedIds: [
        for (final entry in confirmed.entries)
          if (!entry.value) entry.key
      ],
    );
    final byId = await guides;
    return [
      for (final item in result.rankedDiseases)
        if (!preview || item.matchedPresentIds.length >= 2)
          byId[item.disease.id]!
    ];
  }

  Future<List<FirstAidGuide>> predict(String text) async {
    final found = await extract(text);
    return rank(
        {for (final s in found.extractedSymptoms) s.symptomId: !s.isNegated},
        preview: true);
  }

  @disposeMethod
  Future<void> dispose() async {
    final basic = _basic;
    final semantic = _semantic;
    _basic = null;
    _semantic = null;
    await (await basic)?.dispose();
    await (await semantic)?.dispose();
  }
}
