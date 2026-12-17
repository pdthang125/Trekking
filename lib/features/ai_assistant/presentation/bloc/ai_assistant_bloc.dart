import 'package:trekguard_ai/features/ai_assistant/domain/entities/chat_message_entity.dart';

class AiAssistantState {
  const AiAssistantState({
    this.messages = const [],
    this.isOnline = false,
    this.groqEnabled = false,
  });

  final List<ChatMessageEntity> messages;
  final bool isOnline;
  final bool groqEnabled;

  bool get busy => messages.lastOrNull?.pending ?? false;

  AiAssistantState copyWith({
    List<ChatMessageEntity>? messages,
    bool? isOnline,
    bool? groqEnabled,
  }) =>
      AiAssistantState(
        messages: messages ?? this.messages,
        isOnline: isOnline ?? this.isOnline,
        groqEnabled: groqEnabled ?? this.groqEnabled,
      );
}

abstract class AiAssistantEvent {
  const AiAssistantEvent();
}

class SendMessageEvent extends AiAssistantEvent {
  const SendMessageEvent(this.query);
  final String query;
}

class ConnectivityChangedEvent extends AiAssistantEvent {
  const ConnectivityChangedEvent({required this.isOnline});
  final bool isOnline;
}

class ConfigureGroqEvent extends AiAssistantEvent {
  const ConfigureGroqEvent(this.key);
  final String key;
}

class StopReplyEvent extends AiAssistantEvent {
  const StopReplyEvent();
}

class ClearHistoryEvent extends AiAssistantEvent {
  const ClearHistoryEvent();
}
