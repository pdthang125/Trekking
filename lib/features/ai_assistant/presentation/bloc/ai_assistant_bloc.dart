import 'package:trekguard_ai/features/ai_assistant/domain/entities/chat_message_entity.dart';

class AiAssistantState {
  const AiAssistantState({
    this.messages = const [],
    this.isOnline = false,
  });

  final List<ChatMessageEntity> messages;
  final bool isOnline;

  bool get busy => messages.lastOrNull?.reply.pending ?? false;

  AiAssistantState copyWith({
    List<ChatMessageEntity>? messages,
    bool? isOnline,
  }) =>
      AiAssistantState(
        messages: messages ?? this.messages,
        isOnline: isOnline ?? this.isOnline,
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

class StopReplyEvent extends AiAssistantEvent {
  const StopReplyEvent();
}

class ClearHistoryEvent extends AiAssistantEvent {
  const ClearHistoryEvent();
}
