enum ReplyStatus {
  loading,
  ready,
  offline,
  timedOut,
  missingConfig,
  invalidKey,
  rateLimited,
  unavailable,
  stopped
}

class AiReply {
  const AiReply(this.status, {this.text = ''});
  final ReplyStatus status;
  final String text;
  bool get pending => status == ReplyStatus.loading;
}

class ChatMessageEntity {
  const ChatMessageEntity({required this.query, required this.reply});
  final String query;
  final AiReply reply;
  ChatMessageEntity withReply(AiReply reply) =>
      ChatMessageEntity(query: query, reply: reply);
}
