import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'models.dart';
import 'first_aid_engine.dart';
import 'tier3_embedding_extractor.dart';

/// Factory callback invoked INSIDE the background [Isolate] to construct an
/// optional ONNX session (since native handles cannot cross Isolate boundaries).
typedef IsolateSessionFactory = Future<EmbeddingInferenceSession?> Function(
  Uint8List? onnxModelBytes,
);

class _IsolateInitPayload {
  const _IsolateInitPayload({
    required this.replyPort,
    required this.diseasesJson,
    required this.symptomsJson,
    required this.matrixCsv,
    required this.firstAidJson,
    required this.tfidfIndexBytes,
    required this.manifestJson,
    required this.spVocabJson,
    required this.passageEmbeddingsBytes,
    required this.onnxModelBytes,
    required this.sessionFactory,
  });

  final SendPort replyPort;
  final String diseasesJson;
  final String symptomsJson;
  final String matrixCsv;
  final String firstAidJson;
  final Uint8List? tfidfIndexBytes;
  final String? manifestJson;
  final String? spVocabJson;
  final Uint8List? passageEmbeddingsBytes;
  final TransferableTypedData? onnxModelBytes;
  final IsolateSessionFactory? sessionFactory;
}

class _WorkerRequest {
  const _WorkerRequest({
    required this.id,
    required this.type,
    required this.replyPort,
    this.text,
    this.presentIds,
    this.negatedIds,
    this.diseaseId,
  });

  final int id;
  final String type;
  final SendPort replyPort;
  final String? text;
  final List<String>? presentIds;
  final List<String>? negatedIds;
  final String? diseaseId;
}

/// Long-lived background `Isolate` host for [FirstAidEngine] (Spec Section 5).
///
/// Initializes the ONNX Runtime session and binary indices once off the UI
/// thread so symptom extraction and disease ranking never cause frame jank.
class FirstAidIsolateWorker {
  FirstAidIsolateWorker._({
    required Isolate isolate,
    required SendPort commandPort,
  })  : _isolate = isolate,
        _commandPort = commandPort;

  final Isolate _isolate;
  final SendPort _commandPort;
  int _nextRequestId = 0;

  /// Spawns the background Isolate and initializes [FirstAidEngine] once.
  static Future<FirstAidIsolateWorker> spawn({
    required String diseasesJson,
    required String symptomsJson,
    required String matrixCsv,
    required String firstAidJson,
    Uint8List? tfidfIndexBytes,
    String? manifestJson,
    String? spVocabJson,
    Uint8List? passageEmbeddingsBytes,
    Uint8List? onnxModelBytes,
    IsolateSessionFactory? sessionFactory,
  }) async {
    final initReceive = ReceivePort();
    final isolate = await Isolate.spawn<_IsolateInitPayload>(
      _isolateEntryPoint,
      _IsolateInitPayload(
        replyPort: initReceive.sendPort,
        diseasesJson: diseasesJson,
        symptomsJson: symptomsJson,
        matrixCsv: matrixCsv,
        firstAidJson: firstAidJson,
        tfidfIndexBytes: tfidfIndexBytes,
        manifestJson: manifestJson,
        spVocabJson: spVocabJson,
        passageEmbeddingsBytes: passageEmbeddingsBytes,
        onnxModelBytes: onnxModelBytes == null
            ? null
            : TransferableTypedData.fromList([onnxModelBytes]),
        sessionFactory: sessionFactory,
      ),
      debugName: 'FirstAidInferenceIsolate',
    );

    final firstMsg = await initReceive.first;
    initReceive.close();

    if (firstMsg is SendPort) {
      return FirstAidIsolateWorker._(
        isolate: isolate,
        commandPort: firstMsg,
      );
    }
    throw StateError('Failed to initialize FirstAidIsolateWorker: $firstMsg');
  }

  static Future<void> _isolateEntryPoint(_IsolateInitPayload init) async {
    final commandPort = ReceivePort();
    FirstAidEngine? engine;

    EmbeddingInferenceSession? session;
    try {
      session = init.sessionFactory != null
          ? await init
              .sessionFactory!(init.onnxModelBytes?.materialize().asUint8List())
          : null;

      engine = FirstAidEngine.create(
        FirstAidAssetBundle(
          diseasesJson: init.diseasesJson,
          symptomsJson: init.symptomsJson,
          matrixCsv: init.matrixCsv,
          firstAidJson: init.firstAidJson,
          tfidfIndexBytes: init.tfidfIndexBytes,
          manifestJson: init.manifestJson,
          spVocabJson: init.spVocabJson,
          passageEmbeddingsBytes: init.passageEmbeddingsBytes,
          embeddingSession: session,
        ),
      );
      init.replyPort.send(commandPort.sendPort);
    } catch (e) {
      init.replyPort.send('ERROR: $e');
      commandPort.close();
      await session?.close();
      return;
    }

    await for (final msg in commandPort) {
      if (msg is! _WorkerRequest) continue;
      try {
        switch (msg.type) {
          case 'extract':
            final res = await engine.extractSymptoms(msg.text ?? '');
            msg.replyPort.send(res);
          case 'rank':
            final res = engine.rankDiseases(
              presentIds: msg.presentIds ?? const [],
              negatedIds: msg.negatedIds ?? const [],
            );
            msg.replyPort.send(res);
          case 'dispose':
            await engine.dispose();
            msg.replyPort.send(true);
            commandPort.close();
            return;
          default:
            msg.replyPort.send(ArgumentError('Unknown command: ${msg.type}'));
        }
      } catch (e) {
        msg.replyPort.send(StateError(e.toString()));
      }
    }
  }

  Future<T> _send<T>(
    String type, {
    String? text,
    List<String>? presentIds,
    List<String>? negatedIds,
    String? diseaseId,
  }) async {
    final rp = ReceivePort();
    _commandPort.send(
      _WorkerRequest(
        id: _nextRequestId++,
        type: type,
        replyPort: rp.sendPort,
        text: text,
        presentIds: presentIds,
        negatedIds: negatedIds,
        diseaseId: diseaseId,
      ),
    );
    final res = await rp.first;
    rp.close();
    if (res is Error) throw res;
    return res as T;
  }

  /// Runs Step 1-3 symptom extraction inside the background Isolate.
  Future<ExtractionResponse> extractSymptoms(String rawText) {
    return _send<ExtractionResponse>('extract', text: rawText);
  }

  /// Runs Step 5 Log-Odds + Context Gate ranking inside the background Isolate.
  Future<RankingResponse> rankDiseases({
    required List<String> presentIds,
    required List<String> negatedIds,
  }) {
    return _send<RankingResponse>(
      'rank',
      presentIds: presentIds,
      negatedIds: negatedIds,
    );
  }

  /// Shuts down the Isolate and releases native ONNX session resources.
  Future<void> dispose() async {
    try {
      await _send<bool>('dispose').timeout(const Duration(seconds: 2));
    } finally {
      _isolate.kill(priority: Isolate.immediate);
    }
  }
}
