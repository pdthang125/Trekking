import 'dart:async';

import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:trekguard_ai/features/ai_assistant/data/datasources/ai_remote_datasource.dart';
import 'package:trekguard_ai/features/ai_assistant/domain/entities/chat_message_entity.dart';
import 'package:trekguard_ai/features/ai_assistant/domain/repositories/ai_assistant_repository.dart';

@Injectable(as: AiAssistantRepository)
class AiAssistantRepositoryImpl implements AiAssistantRepository {
  AiAssistantRepositoryImpl(this._remote);

  final AiRemoteDatasource _remote;

  @override
  Stream<AiReply> sendMessage({
    required String query,
    Duration cloudTimeout = const Duration(seconds: 30),
  }) {
    final token = CancelToken();
    final replies = StreamController<AiReply>();
    replies.onListen = () async {
      replies.add(await _ask(query, cloudTimeout, token));
      await replies.close();
    };
    replies.onCancel = () {
      if (!replies.isClosed) token.cancel();
    };
    return replies.stream;
  }

  Future<AiReply> _ask(
      String query, Duration timeout, CancelToken token) async {
    try {
      final text = await _remote.askGroq(
        prompt: query,
        timeout: timeout,
        cancelToken: token,
      );
      return AiReply(ReplyStatus.ready, text: text);
    } on MissingGroqConfig {
      return const AiReply(ReplyStatus.missingConfig);
    } on TimeoutException {
      return const AiReply(ReplyStatus.timedOut);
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
      return AiReply(status);
    } on Object {
      return const AiReply(ReplyStatus.unavailable);
    }
  }
}
