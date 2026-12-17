import 'package:trekguard_ai/features/first_aid/domain/entities/first_aid_entities.dart';

enum MessageSource { localModel, groqCloud }

enum ReplyStatus {
  loading,
  ready,
  noMatch,
  offline,
  timedOut,
  invalidKey,
  rateLimited,
  unavailable,
  stopped
}

class AiReply {
  const AiReply(this.source, this.status, {this.text = '', this.guide});

  final MessageSource source;
  final ReplyStatus status;
  final String text;
  final FirstAidGuide? guide;

  bool get pending => status == ReplyStatus.loading;
}

/// One turn has fixed slots so a late reply cannot replace the other source.
class ChatMessageEntity {
  const ChatMessageEntity({
    required this.query,
    this.local = const AiReply(MessageSource.localModel, ReplyStatus.loading),
    this.cloud,
  });

  final String query;
  final AiReply local;
  final AiReply? cloud;

  bool get pending => local.pending || (cloud?.pending ?? false);

  ChatMessageEntity withReply(AiReply reply) => ChatMessageEntity(
        query: query,
        local: reply.source == MessageSource.localModel ? reply : local,
        cloud: reply.source == MessageSource.groqCloud ? reply : cloud,
      );
}
