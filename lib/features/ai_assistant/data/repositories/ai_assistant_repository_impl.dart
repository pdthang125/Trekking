import 'dart:async';

import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:trekguard_ai/features/ai_assistant/data/datasources/ai_local_datasource.dart';
import 'package:trekguard_ai/features/ai_assistant/data/datasources/ai_remote_datasource.dart';
import 'package:trekguard_ai/features/ai_assistant/domain/entities/chat_message_entity.dart';
import 'package:trekguard_ai/features/ai_assistant/domain/repositories/ai_assistant_repository.dart';

@Injectable(as: AiAssistantRepository)
class AiAssistantRepositoryImpl implements AiAssistantRepository {
  AiAssistantRepositoryImpl(this._local, this._remote);

  final AiLocalDatasource _local;
  final AiRemoteDatasource _remote;

  @override
  Stream<AiReply> sendMessage({
    required String query,
    String? groqKey,
    Duration cloudTimeout = const Duration(seconds: 12),
  }) {
    final token = CancelToken();
    final replies = StreamController<AiReply>();
    final key = groqKey?.trim() ?? '';

    Future<void> run() async {
      // Publish each result immediately. Only closing the stream waits for both.
      await Future.wait([
        _lookup(query).then(replies.add),
        if (key.isNotEmpty)
          _ask(query, key, cloudTimeout, token).then(replies.add),
      ]);
      await replies.close();
    }

    replies.onListen = () => unawaited(run());
    replies.onCancel = () {
      if (!replies.isClosed) token.cancel();
    };
    return replies.stream;
  }

  Future<AiReply> _lookup(String query) async {
    const source = MessageSource.localModel;
    try {
      final guide = await _local
          .processOfflineQuery(query)
          .timeout(const Duration(seconds: 20));
      return guide == null
          ? const AiReply(source, ReplyStatus.noMatch)
          : AiReply(source, ReplyStatus.ready, guide: guide);
    } on TimeoutException {
      return const AiReply(source, ReplyStatus.timedOut);
    } on Object {
      return const AiReply(source, ReplyStatus.unavailable);
    }
  }

  Future<AiReply> _ask(
      String query, String key, Duration timeout, CancelToken token) async {
    const source = MessageSource.groqCloud;
    try {
      final text = await _remote.askGroq(
        prompt: query,
        apiKey: key,
        timeout: timeout,
        cancelToken: token,
      );
      return AiReply(source, ReplyStatus.ready, text: text);
    } on TimeoutException {
      return const AiReply(source, ReplyStatus.timedOut);
    } on DioException catch (e) {
      final status = switch (e.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.receiveTimeout ||
        DioExceptionType.sendTimeout =>
          ReplyStatus.timedOut,
        DioExceptionType.connectionError => ReplyStatus.offline,
        DioExceptionType.cancel => ReplyStatus.stopped,
        _ => switch (e.response?.statusCode) {
            401 || 403 => ReplyStatus.invalidKey,
            429 => ReplyStatus.rateLimited,
            _ => ReplyStatus.unavailable,
          },
      };
      return AiReply(source, status);
    } on Object {
      return const AiReply(source, ReplyStatus.unavailable);
    }
  }
}
