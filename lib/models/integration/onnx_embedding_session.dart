import 'dart:typed_data';

import 'package:onnxruntime/onnxruntime.dart';

import '../first_aid_models.dart';

/// Concrete [EmbeddingInferenceSession] backed by `onnxruntime` CPU.
class OnnxRuntimeEmbeddingSession implements EmbeddingInferenceSession {
  OnnxRuntimeEmbeddingSession._(this._session);

  final OrtSession _session;

  /// Initializes ONNX Runtime environment once per Isolate and loads [modelBytes].
  static Future<OnnxRuntimeEmbeddingSession> fromModelBytes(
    Uint8List modelBytes,
  ) async {
    OrtEnv.instance.init();
    final options = OrtSessionOptions();
    try {
      options.setIntraOpNumThreads(2);
      return OnnxRuntimeEmbeddingSession._(
          OrtSession.fromBuffer(modelBytes, options));
    } finally {
      options.release();
    }
  }

  // Already called from the inference isolate.
  @override
  Future<Float32List> runEmbedding(TokenizedSequence tokens) async {
    final shape = [1, tokens.inputIds.length];
    final runOptions = OrtRunOptions();
    final inputs = <String, OrtValue>{};
    List<OrtValue?> outputs = [];
    try {
      inputs['input_ids'] =
          OrtValueTensor.createTensorWithDataList(tokens.inputIds, shape);
      inputs['attention_mask'] =
          OrtValueTensor.createTensorWithDataList(tokens.attentionMask, shape);
      outputs = _session.run(runOptions, inputs);
      final vector = (outputs.single!.value as List).single as List;
      if (vector.length != 384) throw StateError('Invalid E5 output dimension');
      return Float32List.fromList(vector.cast<double>());
    } finally {
      for (final output in outputs) {
        output?.release();
      }
      for (final input in inputs.values) {
        input.release();
      }
      runOptions.release();
    }
  }

  @override
  Future<void> close() async {
    _session.release();
    OrtEnv.instance.release();
  }
}
