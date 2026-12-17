import 'package:injectable/injectable.dart';
import 'package:trekguard_ai/features/ai_assistant/domain/entities/chat_message_entity.dart';
import 'package:trekguard_ai/features/ai_assistant/domain/repositories/ai_assistant_repository.dart';

@injectable
class SendChatMessageUseCase {
  SendChatMessageUseCase(this.repository);

  final AiAssistantRepository repository;

  Stream<AiReply> call(String query, {String? groqKey}) =>
      repository.sendMessage(query: query, groqKey: groqKey);
}
