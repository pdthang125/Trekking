import 'package:trekguard_ai/features/ai_assistant/domain/entities/chat_message_entity.dart';

abstract class AiAssistantRepository {
  Stream<AiReply> sendMessage({
    required String query,
    Duration cloudTimeout = const Duration(seconds: 30),
  });
}
