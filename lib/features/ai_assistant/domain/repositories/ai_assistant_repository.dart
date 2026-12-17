import 'package:trekguard_ai/features/ai_assistant/domain/entities/chat_message_entity.dart';

abstract class AiAssistantRepository {
  /// Starts local inference and, when enabled, a cancellable Groq request.
  Stream<AiReply> sendMessage({
    required String query,
    String? groqKey,
    Duration cloudTimeout = const Duration(seconds: 12),
  });
}
